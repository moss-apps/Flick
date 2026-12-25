#!/usr/bin/env python3
"""Regression tests for tool/install_release.sh without touching a device."""

import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile
import unittest
import zipfile

SCRIPT = Path(__file__).resolve().parents[1] / "install_release.sh"
APP = "com.mossapps.flick"


def make_apk(path: Path, entries: dict[str, bytes]) -> None:
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, data in entries.items():
            archive.writestr(name, data)


def valid_entries() -> dict[str, bytes]:
    return {
        "AndroidManifest.xml": b"manifest",
        "classes.dex": b"dex",
        "lib/arm64-v8a/libapp.so": b"app",
        "lib/arm64-v8a/libflutter.so": b"flutter",
        "lib/arm64-v8a/librust_lib_flick_player.so": b"rust",
    }


class InstallReleaseTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        (self.root / "tool").mkdir()
        self.script = self.root / "tool" / "install_release.sh"
        shutil.copy2(SCRIPT, self.script)
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.adb_log = self.root / "adb.log"
        self.source_apk = self.root / "input.apk"
        make_apk(self.source_apk, valid_entries())
        self._write_fakes()

    def tearDown(self) -> None:
        self.temp.cleanup()

    def _write_executable(self, name: str, body: str) -> None:
        path = self.bin / name
        path.write_text("#!/usr/bin/env bash\nset -euo pipefail\n" + body)
        path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

    def _write_fakes(self) -> None:
        self._write_executable(
            "flutter",
            'flavor=full\n'
            'previous=""\n'
            'for arg in "$@"; do\n'
            '  if [[ "$previous" == "--flavor" ]]; then flavor="$arg"; fi\n'
            '  previous="$arg"\n'
            'done\n'
            f'cp "$FAKE_APK_SOURCE" '
            f'"{self.root}/build/app/outputs/flutter-apk/app-${{flavor}}-release.apk"\n',
        )
        (self.root / "build/app/outputs/flutter-apk").mkdir(parents=True)
        self._write_executable(
            "aapt",
            'printf "package: name=\'%s\' versionCode=\'%s\' versionName=\'%s\'\\n" '
            '"${FAKE_APK_PACKAGE:-com.mossapps.flick}" '
            '"${FAKE_APK_VERSION_CODE:-37}" '
            '"${FAKE_APK_VERSION_NAME:-0.25.0-beta.1}"\n',
        )
        self._write_executable(
            "apksigner",
            'if [[ "${FAKE_APKSIGNER_FAIL:-0}" == 1 ]]; then exit 1; fi\n',
        )
        self._write_executable(
            "adb",
            f'printf "%s\\n" "$*" >> "{self.adb_log}"\n'
            'if [[ "$1" == "-s" ]]; then shift 2; fi\n'
            'if [[ "$1" == "get-state" ]]; then echo device; exit 0; fi\n'
            'if [[ "$1" == "shell" ]]; then\n'
            '  if [[ "${2:-}" == "getprop" ]]; then echo arm64-v8a,armeabi-v7a; exit 0; fi\n'
            '  if [[ "${2:-}" == "dumpsys" ]]; then\n'
            '    echo "versionCode=${FAKE_INSTALLED_VERSION:-36} minSdk=26"\n'
            '    exit 0\n'
            '  fi\n'
            'fi\n'
            'if [[ "$1" == "install" ]]; then echo "Performing Streamed Install"; echo Success; exit 0; fi\n'
            'exit 1\n',
        )

    def run_script(
        self, flavor: str = "full", **env_overrides: str
    ) -> subprocess.CompletedProcess[str]:
        env = os.environ.copy()
        env["PATH"] = f"{self.bin}:{env['PATH']}"
        env["FAKE_APK_SOURCE"] = str(self.source_apk)
        env.update(env_overrides)
        return subprocess.run(
            [str(self.script), "emulator-5554", flavor],
            env=env,
            text=True,
            capture_output=True,
            check=False,
        )

    def adb_lines(self) -> list[str]:
        if not self.adb_log.exists():
            return []
        return self.adb_log.read_text().splitlines()

    def diagnostic_logs(self) -> list[Path]:
        return list((self.root / "build/install-diagnostics").glob("install-*.log"))

    def test_valid_apk_installs_in_place_without_uninstall(self) -> None:
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = self.adb_lines()
        self.assertTrue(any(" install -r " in line for line in lines), lines)
        self.assertFalse(any("uninstall" in line.lower() for line in lines), lines)
        self.assertIn("Installed successfully", result.stdout)

    def test_missing_dex_never_calls_adb_install(self) -> None:
        entries = valid_entries()
        entries.pop("classes.dex")
        make_apk(self.source_apk, entries)
        result = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(any(" install" in line for line in self.adb_lines()))
        self.assertFalse(any("uninstall" in line.lower() for line in self.adb_lines()))
        self.assertEqual(len(self.diagnostic_logs()), 1)
        self.assertIn("missingEntry=classes*.dex", self.diagnostic_logs()[0].read_text())

    def test_signature_failure_never_calls_adb_install(self) -> None:
        result = self.run_script(FAKE_APKSIGNER_FAIL="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(any(" install" in line for line in self.adb_lines()))
        self.assertIn("apksigner=verify_failed", self.diagnostic_logs()[0].read_text())

    def test_downgrade_refused_without_uninstall(self) -> None:
        result = self.run_script(FAKE_INSTALLED_VERSION="38")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(any(" install" in line for line in self.adb_lines()))
        self.assertTrue(any("dumpsys package" in line for line in self.adb_lines()))
        self.assertIn("Refusing to downgrade", self.diagnostic_logs()[0].read_text())

    def test_canary_flavor_requires_canary_package(self) -> None:
        result = self.run_script(
            "canary",
            FAKE_APK_PACKAGE="com.mossapps.flick.canary",
            FAKE_INSTALLED_VERSION="0",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Installed successfully", result.stdout)
        self.assertTrue(
            any("dumpsys package com.mossapps.flick.canary" in line for line in self.adb_lines())
        )

    def test_canary_flavor_rejects_regular_package(self) -> None:
        result = self.run_script("canary", FAKE_APK_PACKAGE="com.mossapps.flick")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(any(" install" in line for line in self.adb_lines()))
        self.assertIn(
            "APK package is not com.mossapps.flick.canary",
            self.diagnostic_logs()[0].read_text(),
        )


if __name__ == "__main__":
    unittest.main()

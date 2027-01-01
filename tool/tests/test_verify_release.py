import contextlib
import io
import json
import shutil
import struct
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest import mock

TOOL_DIR = Path(__file__).resolve().parents[1]
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import verify_release as verify  # noqa: E402

FIXED_TIME = (2020, 1, 1, 0, 0, 0)
SIGNER = "ab" * 32
VERSION = "0.25.0-beta.1"
VERSION_CODE = 37


def make_elf(align: int = 0x4000, elf_class: int = 2) -> bytes:
    """Build a minimal little-endian ELF with one aligned PT_LOAD segment."""
    if elf_class == 2:
        header = bytearray(64)
        header[:6] = b"\x7fELF\x02\x01"
        struct.pack_into("<Q", header, 32, 64)
        struct.pack_into("<H", header, 54, 56)
        struct.pack_into("<H", header, 56, 1)
        program = bytearray(56)
        struct.pack_into("<I", program, 0, 1)
        struct.pack_into("<Q", program, 48, align)
        return bytes(header + program)
    header = bytearray(52)
    header[:6] = b"\x7fELF\x01\x01"
    struct.pack_into("<I", header, 28, 52)
    struct.pack_into("<H", header, 42, 32)
    struct.pack_into("<H", header, 44, 1)
    program = bytearray(32)
    struct.pack_into("<I", program, 0, 1)
    struct.pack_into("<I", program, 28, align)
    return bytes(header + program)


def write_zip(path: Path, entries: dict[str, bytes]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w") as archive:
        for name, data in entries.items():
            info = zipfile.ZipInfo(name, date_time=FIXED_TIME)
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, data)


def artifact_entries(
    kind: str,
    abis: list[str],
    discord: bool = True,
    arm64_align: int = 0x4000,
) -> dict[str, bytes]:
    prefix = "base/" if kind == "aab" else ""
    entries: dict[str, bytes] = {
        f"{prefix}{'dex/classes.dex' if kind == 'aab' else 'classes.dex'}": b"dex"
    }
    libraries = [
        "libapp.so",
        "libflutter.so",
        "librust_lib_flick_player.so",
        "libflick_discord.so",
    ]
    if discord:
        libraries.append("libdiscord_partner_sdk.so")
    for abi in abis:
        for library in libraries:
            align = arm64_align if abi == "arm64-v8a" else 0x4000
            entries[f"{prefix}lib/{abi}/{library}"] = make_elf(align)
    return entries


def make_artifact(
    path: Path,
    kind: str,
    abis: list[str],
    discord: bool = True,
    arm64_align: int = 0x4000,
) -> None:
    write_zip(path, artifact_entries(kind, abis, discord, arm64_align))


def badging(
    package: str = verify.RELEASE_PACKAGE,
    version_code: int = VERSION_CODE,
    version_name: str = VERSION,
    permissions: tuple[str, ...] = (
        verify.PERMISSION_MANAGE_EXTERNAL_STORAGE,
        verify.PERMISSION_ANDROID_AUTO,
    ),
    label: str = "Flick",
) -> str:
    lines = [
        f"package: name='{package}' versionCode='{version_code}' "
        f"versionName='{version_name}'",
        "minSdkVersion:'26'",
    ]
    lines.extend(f"uses-permission: name='{permission}'" for permission in permissions)
    lines.append(f"application-label:'{label}'")
    return "\n".join(lines) + "\n"


def manifest_xml(
    package: str = verify.RELEASE_PACKAGE,
    version_code: int = VERSION_CODE,
    version_name: str = VERSION,
    permissions: tuple[str, ...] = (),
) -> str:
    permission_xml = "".join(
        f'<uses-permission android:name="{permission}"/>' for permission in permissions
    )
    return (
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android" '
        f'package="{package}" android:versionCode="{version_code}" '
        f'android:versionName="{version_name}">'
        '<uses-sdk android:minSdkVersion="26"/>'
        f"{permission_xml}</manifest>"
    )


def colon_digest(digest: str) -> str:
    return ":".join(digest[i : i + 2] for i in range(0, len(digest), 2)).upper()


class FakeRunner(verify.CommandRunner):
    def __init__(self, handler):
        self.handler = handler
        self.commands: list[list[str]] = []

    def run(self, args, cwd=None, timeout=None):
        command = [str(arg) for arg in args]
        self.commands.append(command)
        return self.handler(command)


class DefaultToolHandler:
    def __init__(self, **overrides):
        self.options = {
            "apk_badging": badging(),
            "play_badging": badging(permissions=()),
            "aab_xml": manifest_xml(permissions=(verify.PERMISSION_MANAGE_EXTERNAL_STORAGE,)),
            "signer": SIGNER,
            "jarsigner_ok": True,
            "jarsigner_text": "jar verified.",
            "aapt2_rc": 0,
            "apksigner_rc": 0,
        }
        self.options.update(overrides)

    def __call__(self, command):
        if command[0] == "aapt2":
            uses_play = any("play" in argument for argument in command)
            badging_text = (
                self.options["play_badging"] if uses_play else self.options["apk_badging"]
            )
            return verify.CommandResult(command, self.options["aapt2_rc"], badging_text, "")
        if command[0] == "apksigner":
            return verify.CommandResult(
                command,
                self.options["apksigner_rc"],
                f"Signer #1 certificate SHA-256 digest: {self.options['signer']}\n",
                "",
            )
        if command[0] == "java" and "dump" in command and "manifest" in command:
            return verify.CommandResult(command, 0, self.options["aab_xml"], "")
        if command[0] == "jarsigner":
            return verify.CommandResult(
                command,
                0 if self.options["jarsigner_ok"] else 1,
                self.options["jarsigner_text"] + "\n",
                "",
            )
        if command[0] == "keytool" and "-printcert" in command:
            return verify.CommandResult(
                command,
                0,
                f"Certificate fingerprints:\n SHA256: {colon_digest(self.options['signer'])}\n",
                "",
            )
        if command[0] == "keytool" and "-list" in command:
            return verify.CommandResult(
                command,
                0,
                f"SHA256: {colon_digest(self.options['signer'])}\n",
                "",
            )
        return verify.CommandResult(command, 127, "", "unexpected command")


def toolchain() -> verify.Toolchain:
    return verify.Toolchain(
        aapt2="aapt2",
        apksigner="apksigner",
        jarsigner="jarsigner",
        keytool="keytool",
        java="java",
        bundletool=("java", "-jar", "bundletool.jar"),
        issues=[],
    )


def apk_spec(flavor: str = "full", abis=None, **extra) -> dict:
    package = verify.CANARY_PACKAGE if flavor == "canary" else verify.RELEASE_PACKAGE
    label = "Flick Nightly" if flavor == "canary" else "Flick"
    spec = {
        "id": "test-apk",
        "path": "github/flick_0.25.0-beta.1-official-arm64-v8a.apk",
        "kind": "apk",
        "flavor": flavor,
        "distribution": "github",
        "expected_package": package,
        "expected_label": label,
        "expected_abis": ["arm64-v8a"] if abis is None else abis,
        "expect_discord": True,
        "expected_signer_sha256": SIGNER,
        "expected_version_name": VERSION,
        "expected_version_code": VERSION_CODE,
    }
    spec.update(extra)
    return spec


class VerifyReleaseTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_elf_alignment_checks_64_and_32_bit_segments(self) -> None:
        self.assertEqual(verify.check_elf_alignment(make_elf(0x4000))[0], True)
        self.assertEqual(verify.check_elf_alignment(make_elf(0x10000))[0], True)
        self.assertEqual(verify.check_elf_alignment(make_elf(0x1000))[0], False)
        self.assertEqual(
            verify.check_elf_alignment(make_elf(0x4000, elf_class=1))[0], True
        )
        self.assertEqual(verify.check_elf_alignment(b"not an elf"), (False, "not an ELF file"))

    def test_verify_artifact_passes_full_arm64_apk(self) -> None:
        apk = self.root / "app.apk"
        make_artifact(apk, "apk", ["arm64-v8a"])
        handler = DefaultToolHandler()
        runner = FakeRunner(handler)
        result = verify.verify_artifact(apk, apk_spec(), toolchain(), runner)
        self.assertEqual(result["status"], "PASS", result)
        self.assertEqual(result["metadata"]["package"], verify.RELEASE_PACKAGE)
        self.assertEqual(result["metadata"]["version_code"], 37)
        self.assertEqual(result["metadata"]["signer_sha256"], SIGNER)
        self.assertTrue(all(check["status"] == "PASS" for check in result["checks"]))

    def test_verify_artifact_reports_package_permission_and_version_failures(self) -> None:
        apk = self.root / "app.apk"
        make_artifact(apk, "apk", ["arm64-v8a"])
        handler = DefaultToolHandler(
            apk_badging=badging(
                package="com.mossapps.flick.canary",
                version_code=38,
                version_name="9.9.9",
                permissions=(verify.PERMISSION_REQUEST_INSTALL_PACKAGES,),
            )
        )
        result = verify.verify_artifact(
            apk,
            apk_spec(expected_signer_sha256="cd" * 32),
            toolchain(),
            FakeRunner(handler),
        )
        self.assertEqual(result["status"], "FAIL")
        failed = {check["name"] for check in result["checks"] if check["status"] == "FAIL"}
        self.assertIn("package", failed)
        self.assertIn("versionName", failed)
        self.assertIn("versionCode", failed)
        self.assertIn("distribution permissions", failed)
        self.assertIn("signing certificate matches expected key", failed)

    def test_verify_artifact_rejects_wrong_abi_and_missing_discord_lib(self) -> None:
        apk = self.root / "nodiscord.apk"
        make_artifact(apk, "apk", ["arm64-v8a"], discord=False)
        failure = verify.verify_artifact(
            apk,
            apk_spec(expect_discord=True),
            toolchain(),
            FakeRunner(DefaultToolHandler()),
        )
        self.assertEqual(failure["status"], "FAIL")
        failed = {check["name"] for check in failure["checks"] if check["status"] == "FAIL"}
        self.assertIn("native libraries & Discord packaging", failed)

        extra_apk = self.root / "extra.apk"
        make_artifact(extra_apk, "apk", ["arm64-v8a", "armeabi-v7a"], discord=True)
        spec = apk_spec(abis=["arm64-v8a"], expect_discord=False)
        result = verify.verify_artifact(
            extra_apk, spec, toolchain(), FakeRunner(DefaultToolHandler())
        )
        failed = {check["name"] for check in result["checks"] if check["status"] == "FAIL"}
        self.assertIn("packaged ABIs", failed)
        self.assertIn("native libraries & Discord packaging", failed)

    def test_verify_artifact_rejects_4k_page_alignment(self) -> None:
        apk = self.root / "unaligned.apk"
        make_artifact(apk, "apk", ["arm64-v8a"], arm64_align=0x1000)
        result = verify.verify_artifact(
            apk, apk_spec(), toolchain(), FakeRunner(DefaultToolHandler())
        )
        self.assertEqual(result["status"], "FAIL")
        failed = {check["name"] for check in result["checks"] if check["status"] == "FAIL"}
        self.assertIn("16 KB ELF alignment", failed)

    def test_verify_aab_manifest_and_signature(self) -> None:
        aab = self.root / "app.aab"
        make_artifact(aab, "aab", ["arm64-v8a", "armeabi-v7a", "x86_64"])
        spec = apk_spec(
            flavor="play",
            abis=["arm64-v8a", "armeabi-v7a", "x86_64"],
            kind="aab",
            path="play/flick_0.25.0-beta.1-official-play.aab",
        )
        handler = DefaultToolHandler(aab_xml=manifest_xml())
        result = verify.verify_artifact(aab, spec, toolchain(), FakeRunner(handler))
        self.assertEqual(result["status"], "PASS", result)
        self.assertEqual(result["metadata"]["version_name"], VERSION)
        self.assertEqual(result["metadata"]["permissions"], [])
        self.assertTrue(all(check["status"] == "PASS" for check in result["checks"]))

    def test_verify_aab_rejects_forbidden_permissions(self) -> None:
        aab = self.root / "app.aab"
        make_artifact(aab, "aab", ["arm64-v8a"])
        handler = DefaultToolHandler(
            aab_xml=manifest_xml(permissions=(verify.PERMISSION_MANAGE_EXTERNAL_STORAGE,))
        )
        result = verify.verify_artifact(
            aab,
            apk_spec(flavor="play", kind="aab", abis=["arm64-v8a"]),
            toolchain(),
            FakeRunner(handler),
        )
        failed = {check["name"] for check in result["checks"] if check["status"] == "FAIL"}
        self.assertIn("distribution permissions", failed)

    def test_checksum_parser_rejects_duplicates_and_malformed_lines(self) -> None:
        valid = self.root / "SHA256SUMS"
        valid.write_text(f"{SIGNER}  a.apk\n", encoding="utf-8")
        self.assertEqual(verify.parse_checksum_file(valid), {"a.apk": SIGNER})
        duplicate = self.root / "duplicate"
        duplicate.write_text(
            f"{SIGNER}  a.apk\n{SIGNER}  a.apk\n", encoding="utf-8"
        )
        with self.assertRaises(verify.VerificationError):
            verify.parse_checksum_file(duplicate)
        malformed = self.root / "malformed"
        malformed.write_text("not a checksum\n", encoding="utf-8")
        with self.assertRaises(verify.VerificationError):
            verify.parse_checksum_file(malformed)

    def _make_release_directory(self, include_validation: bool = False) -> Path:
        release_dir = self.root / "release"
        (release_dir / "github").mkdir(parents=True)
        (release_dir / "play").mkdir()
        (release_dir / "reports").mkdir()
        (release_dir / "validation").mkdir()
        arm64_name, universal_name = verify.expected_github_names(VERSION)
        make_artifact(release_dir / "github" / arm64_name, "apk", ["arm64-v8a"])
        make_artifact(
            release_dir / "github" / universal_name,
            "apk",
            ["arm64-v8a", "armeabi-v7a", "x86_64"],
        )
        make_artifact(
            release_dir / "play" / f"flick_{VERSION}-official-play.aab",
            "aab",
            ["arm64-v8a", "armeabi-v7a", "x86_64"],
        )
        specs = [
            {
                "id": "github-arm64",
                "path": f"github/{arm64_name}",
                "kind": "apk",
                "flavor": "full",
                "distribution": "github",
                "expected_package": verify.RELEASE_PACKAGE,
                "expected_label": "Flick",
                "expected_abis": ["arm64-v8a"],
                "expect_discord": True,
                "expected_signer_sha256": SIGNER,
            },
            {
                "id": "github-universal",
                "path": f"github/{universal_name}",
                "kind": "apk",
                "flavor": "full",
                "distribution": "github",
                "expected_package": verify.RELEASE_PACKAGE,
                "expected_label": "Flick",
                "expected_abis": ["arm64-v8a", "armeabi-v7a", "x86_64"],
                "expect_discord": True,
                "expected_signer_sha256": SIGNER,
            },
            {
                "id": "play-aab",
                "path": f"play/flick_{VERSION}-official-play.aab",
                "kind": "aab",
                "flavor": "play",
                "distribution": "play",
                "expected_package": verify.RELEASE_PACKAGE,
                "expected_label": "Flick",
                "expected_abis": ["arm64-v8a", "armeabi-v7a", "x86_64"],
                "expect_discord": True,
                "expected_signer_sha256": SIGNER,
            },
        ]
        distribution_specs = list(specs)
        if include_validation:
            spec = {
                "id": "validation-play-arm64",
                "path": "validation/play-arm64-v8a.apk",
                "kind": "apk",
                "flavor": "play",
                "distribution": "validation",
                "expected_package": verify.RELEASE_PACKAGE,
                "expected_label": "Flick",
                "expected_abis": ["arm64-v8a"],
                "expect_discord": True,
                "expected_signer_sha256": SIGNER,
            }
            make_artifact(release_dir / "validation/play-arm64-v8a.apk", "apk", ["arm64-v8a"])
            specs.append(spec)
        manifest = {
            "release": {"version": VERSION, "version_code": VERSION_CODE},
            "repo_root": str(self.root),
            "artifacts": specs,
        }
        (release_dir / "reports/build-manifest.json").write_text(
            json.dumps(manifest), encoding="utf-8"
        )

        def digest(relative: str) -> str:
            import hashlib

            return hashlib.sha256((release_dir / relative).read_bytes()).hexdigest()

        public_entries = [
            (Path(spec["path"]).name, digest(spec["path"]))
            for spec in distribution_specs
            if spec["distribution"] == "github"
        ]
        (release_dir / "github/SHA256SUMS").write_text(
            "".join(f"{value}  {name}\n" for name, value in sorted(public_entries)),
            encoding="utf-8",
        )
        private_entries = [
            (spec["path"], digest(spec["path"]))
            for spec in distribution_specs
            if spec["distribution"] in ("github", "play")
        ]
        (release_dir / "reports/checksums.sha256").write_text(
            "".join(f"{value}  {name}\n" for name, value in sorted(private_entries)),
            encoding="utf-8",
        )
        return release_dir

    def test_verify_release_directory_checks_checksums_and_excludes_validation(self) -> None:
        release_dir = self._make_release_directory(include_validation=True)
        handler = DefaultToolHandler(
            aab_xml=manifest_xml(),
            apk_badging=badging(),
        )
        # Play APK validation is not part of checksum files but still verified.
        report = verify.verify_release_directory(
            release_dir,
            runner=FakeRunner(handler),
            toolchain=toolchain(),
            generated_at="2026-01-01T00:00:00+00:00",
        )
        self.assertEqual(report["status"], "PASS", report)
        self.assertEqual(report["summary"]["artifacts"], 4)
        self.assertEqual(report["summary"]["checks_failed"], 0)

    def test_verify_release_directory_rejects_bad_filenames_and_checksums(self) -> None:
        release_dir = self._make_release_directory()
        manifest_path = release_dir / "reports/build-manifest.json"
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        old_name = "flick_0.25.0-beta.1-official-full-arm64-v8a.apk"
        original = release_dir / "github" / verify.expected_github_names(VERSION)[0]
        renamed = release_dir / "github" / old_name
        original.rename(renamed)
        manifest["artifacts"][0]["path"] = f"github/{old_name}"
        manifest_path.write_text(json.dumps(manifest), encoding="utf-8")
        (release_dir / "github/SHA256SUMS").write_text(
            f"{'0' * 64}  {old_name}\n", encoding="utf-8"
        )
        report = verify.verify_release_directory(
            release_dir,
            runner=FakeRunner(DefaultToolHandler()),
            toolchain=toolchain(),
        )
        self.assertEqual(report["status"], "FAIL")
        failed = {
            check["name"]
            for check in report["global_checks"]
            if check["status"] == "FAIL"
        }
        self.assertIn("updater-compatible GitHub filenames", failed)
        self.assertIn("public GitHub SHA256SUMS", failed)
        self.assertIn("private release checksums", failed)

    def test_discover_toolchain_from_temp_sdk_and_bundletool_jar(self) -> None:
        sdk = self.root / "sdk"
        for version in ("30.0.0", "36.1.0"):
            build_tools = sdk / "build-tools" / version
            build_tools.mkdir(parents=True)
            (build_tools / "aapt2").write_text("", encoding="utf-8")
            (build_tools / "apksigner").write_text("", encoding="utf-8")
        (self.root / "android").mkdir()
        (self.root / "android/local.properties").write_text(
            f"sdk.dir={sdk}\n", encoding="utf-8"
        )
        java_home = self.root / "jdk"
        (java_home / "bin").mkdir(parents=True)
        for name in ("java", "keytool", "jarsigner"):
            (java_home / "bin" / name).write_text("", encoding="utf-8")
        jar = self.root / "bundletool.jar"
        jar.write_text("", encoding="utf-8")
        discovered = verify.discover_toolchain(
            self.root,
            env={
                "ANDROID_HOME": "",
                "ANDROID_SDK_ROOT": "",
                "JAVA_HOME": str(java_home),
                "PATH": "",
                "HOME": str(self.root),
                "BUNDLETOOL_JAR": str(jar),
            },
        )
        self.assertEqual(discovered.issues, [])
        self.assertEqual(discovered.aapt2, str(sdk / "build-tools/36.1.0/aapt2"))
        self.assertEqual(discovered.apksigner, str(sdk / "build-tools/36.1.0/apksigner"))
        self.assertEqual(
            discovered.bundletool,
            (str(java_home / "bin/java"), "-jar", str(jar)),
        )

    def test_keystore_sha256_parses_keytool_fingerprint(self) -> None:
        keystore = self.root / "release.keystore"
        keystore.write_bytes(b"fake")
        handler = DefaultToolHandler(signer=SIGNER)
        runner = FakeRunner(handler)
        digest = verify.keystore_sha256(
            toolchain(), keystore, "secret", "flick", runner
        )
        self.assertEqual(digest, SIGNER)
        command = runner.commands[-1]
        self.assertIn("-list", command)
        self.assertIn("flick", command)

    def test_cli_missing_manifest_and_patched_success_json(self) -> None:
        missing = self.root / "missing"
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            self.assertEqual(verify.main([str(missing)]), 2)
        self.assertIn("build manifest not found", stderr.getvalue())

        fake_report = {
            "release_version": VERSION,
            "release_version_code": VERSION_CODE,
            "global_checks": [{"name": "g", "status": "PASS", "detail": "ok"}],
            "artifacts": [],
            "summary": {"checks_passed": 1, "checks_failed": 0},
            "status": "PASS",
        }
        stdout = io.StringIO()
        with mock.patch.object(
            verify, "verify_release_directory", return_value=fake_report
        ), contextlib.redirect_stdout(stdout):
            self.assertEqual(verify.main([str(self.root), "--format", "json"]), 0)
        self.assertEqual(json.loads(stdout.getvalue())["status"], "PASS")

        fake_report["status"] = "FAIL"
        with mock.patch.object(
            verify, "verify_release_directory", return_value=fake_report
        ), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(verify.main([str(self.root)]), 1)


if __name__ == "__main__":
    unittest.main()

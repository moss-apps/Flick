import json
import shutil
import struct
import sys
import tempfile
import unittest
from pathlib import Path

TOOL_DIR = Path(__file__).resolve().parents[1]
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import prepare_release as prepare  # noqa: E402
import verify_release as verify  # noqa: E402

VERSION = "0.25.0-beta.1"
VERSION_CODE = 37
COMMIT = "a" * 40
SHORT_COMMIT = "aaaaaaa"
RELEASE_SIGNER = "11" * 32
CANARY_SIGNER = "22" * 32
FIXED_TIME = (2020, 1, 1, 0, 0, 0)


def make_elf(align: int = 0x4000) -> bytes:
    header = bytearray(64)
    header[:6] = b"\x7fELF\x02\x01"
    struct.pack_into("<Q", header, 32, 64)
    struct.pack_into("<H", header, 54, 56)
    struct.pack_into("<H", header, 56, 1)
    program = bytearray(56)
    struct.pack_into("<I", program, 0, 1)
    struct.pack_into("<Q", program, 48, align)
    return bytes(header + program)


def write_zip(path: Path, entries: dict[str, bytes]) -> None:
    import zipfile

    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w") as archive:
        for name, data in entries.items():
            info = zipfile.ZipInfo(name, date_time=FIXED_TIME)
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, data)


def artifact_entries(
    kind: str, abis: list[str], discord: bool = True
) -> dict[str, bytes]:
    prefix = "base/" if kind == "aab" else ""
    entries = {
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
            entries[f"{prefix}lib/{abi}/{library}"] = make_elf()
    return entries


def colon_digest(digest: str) -> str:
    return ":".join(digest[i : i + 2] for i in range(0, len(digest), 2)).upper()


def badging(
    package: str,
    permissions: tuple[str, ...],
    label: str,
) -> str:
    lines = [
        f"package: name='{package}' versionCode='{VERSION_CODE}' versionName='{VERSION}'",
        "minSdkVersion:'26'",
    ]
    lines.extend(f"uses-permission: name='{permission}'" for permission in permissions)
    lines.append(f"application-label:'{label}'")
    return "\n".join(lines) + "\n"


def manifest_xml(package: str, permissions: tuple[str, ...]) -> str:
    permission_xml = "".join(
        f'<uses-permission android:name="{permission}"/>' for permission in permissions
    )
    return (
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android" '
        f'package="{package}" android:versionCode="{VERSION_CODE}" '
        f'android:versionName="{VERSION}">'
        '<uses-sdk android:minSdkVersion="26"/>'
        f"{permission_xml}</manifest>"
    )


FULL_PERMISSIONS = (
    verify.PERMISSION_MANAGE_EXTERNAL_STORAGE,
    verify.PERMISSION_ANDROID_AUTO,
)
CANARY_PERMISSIONS = (
    verify.PERMISSION_MANAGE_EXTERNAL_STORAGE,
    verify.PERMISSION_ANDROID_AUTO,
    verify.PERMISSION_REQUEST_INSTALL_PACKAGES,
)
PLATFORM_ABIS = {
    "android-arm": "armeabi-v7a",
    "android-arm64": "arm64-v8a",
    "android-x64": "x86_64",
}
TARGETS = {
    "arm64-v8a": "aarch64-linux-android",
    "armeabi-v7a": "armv7-linux-androideabi",
    "x86_64": "x86_64-linux-android",
}


class FakeReleaseRunner(verify.CommandRunner):
    """Simulate git, Gradle/Flutter outputs, keytool, and verification tools."""

    def __init__(
        self,
        repo: Path,
        *,
        tag_commit: str | None = None,
        fail_build: bool = False,
        dirty: bool = False,
    ) -> None:
        self.repo = repo
        self.tag_commit = tag_commit or COMMIT
        self.fail_build = fail_build
        self.dirty = dirty
        self.commands: list[list[str]] = []
        self.build_commands: list[list[str]] = []

    def run(self, args, cwd=None, timeout=None):
        command = [str(arg) for arg in args]
        self.commands.append(command)
        tool = command[0]
        if tool == "git":
            return self._git(command[1:])
        if tool == "flutter":
            return self._flutter(command)
        if tool == "keytool":
            return self._keytool(command)
        if tool in ("aapt2", "apksigner", "jarsigner", "java", "fake-host-check"):
            return self._verification(command)
        return verify.CommandResult(command, 127, "", f"unexpected command: {tool}")

    def _git(self, args: list[str]) -> verify.CommandResult:
        command = ["git", *args]
        if args[:2] == ["rev-parse", "HEAD"]:
            return verify.CommandResult(command, 0, COMMIT + "\n")
        if args[:3] == ["rev-parse", "--short", "HEAD"]:
            return verify.CommandResult(command, 0, SHORT_COMMIT + "\n")
        if args[:2] == ["branch", "--show-current"]:
            return verify.CommandResult(command, 0, "versionF\n")
        if args[:2] == ["status", "--porcelain"]:
            return verify.CommandResult(command, 0, " M file\n" if self.dirty else "")
        if args[:3] == ["rev-parse", "-q", "--verify"] and args[3].startswith("refs/tags/"):
            return verify.CommandResult(command, 0, self.tag_commit + "\n")
        if args[:2] == ["ls-remote", "--tags"]:
            return verify.CommandResult(
                command,
                0,
                f"{self.tag_commit}\trefs/tags/{VERSION}\n",
            )
        if args[:3] == ["rev-parse", "--verify", "--quiet"]:
            return verify.CommandResult(command, 0, COMMIT + "\n")
        if args[:2] == ["merge-base", "--is-ancestor"]:
            return verify.CommandResult(command, 0, "")
        if args[:2] == ["tag", "--list"]:
            return verify.CommandResult(command, 0, "0.24.0\n")
        if args[:1] == ["show"] and args[1] == "0.24.0:pubspec.yaml":
            return verify.CommandResult(command, 0, "version: 0.24.0+36\n")
        return verify.CommandResult(command, 1, "", "unsupported git command")

    def _flutter(self, command: list[str]) -> verify.CommandResult:
        if self.fail_build:
            return verify.CommandResult(command, 1, "", "fake build failure\n")
        self.build_commands.append(command)
        if command[1:3] == ["build", "apk"]:
            flavor = command[command.index("--flavor") + 1]
            platforms = command[command.index("--target-platform") + 1].split(",")
            source = (
                self.repo
                / "build/app/outputs/flutter-apk"
                / f"app-{flavor}-release.apk"
            )
            kind = "apk"
        elif command[1:3] == ["build", "appbundle"]:
            flavor = command[command.index("--flavor") + 1]
            platforms = ["android-arm", "android-arm64", "android-x64"]
            source = self.repo / "build/app/outputs/bundle/playRelease/app-play-release.aab"
            kind = "aab"
        else:
            return verify.CommandResult(command, 1, "", "unexpected flutter command")
        abis = sorted(PLATFORM_ABIS[platform] for platform in platforms)
        discord = not any("discord.application.id=0" in arg for arg in command)
        write_zip(source, artifact_entries(kind, abis, discord))
        mapping = (
            self.repo
            / "build/app/outputs/mapping"
            / f"{flavor}Release/mapping.txt"
        )
        mapping.parent.mkdir(parents=True, exist_ok=True)
        mapping.write_text(f"mapping {flavor}\n", encoding="utf-8")
        symbols = (
            self.repo
            / "build/app/outputs/native-debug-symbols"
            / f"{flavor}Release/native-debug-symbols.zip"
        )
        write_zip(symbols, {"symbols.txt": f"{flavor} symbols".encode()})
        for triple in TARGETS.values():
            rust_lib = (
                self.repo
                / "build/rust_lib_flick_player/build"
                / triple
                / "release/librust_lib_flick_player.so"
            )
            rust_lib.parent.mkdir(parents=True, exist_ok=True)
            rust_lib.write_bytes(make_elf())
        return verify.CommandResult(command, 0, "fake build ok\n")

    def _signer_for_path(self, path: str) -> str:
        return CANARY_SIGNER if "canary" in Path(path).name else RELEASE_SIGNER

    def _keytool(self, command: list[str]) -> verify.CommandResult:
        if "-list" in command:
            alias = (
                command[command.index("-alias") + 1]
                if "-alias" in command
                else ""
            )
            digest = (
                CANARY_SIGNER
                if "canary" in alias or "nightly" in alias
                else RELEASE_SIGNER
            )
            return verify.CommandResult(command, 0, f"SHA256: {colon_digest(digest)}\n")
        if "-printcert" in command:
            digest = self._signer_for_path(command[-1])
            return verify.CommandResult(
                command, 0, f"Certificate fingerprints:\n SHA256: {colon_digest(digest)}\n"
            )
        return verify.CommandResult(command, 1, "", "unexpected keytool command")

    def _verification(self, command: list[str]) -> verify.CommandResult:
        tool = command[0]
        if tool == "fake-host-check":
            return verify.CommandResult(command, 0, "ok\n")
        if tool == "aapt2":
            name = Path(command[-1]).name
            if "canary" in name:
                text = badging(
                    verify.CANARY_PACKAGE, CANARY_PERMISSIONS, "Flick Nightly"
                )
            elif "play" in name:
                text = badging(verify.RELEASE_PACKAGE, (), "Flick")
            else:
                text = badging(verify.RELEASE_PACKAGE, FULL_PERMISSIONS, "Flick")
            return verify.CommandResult(command, 0, text)
        if tool == "apksigner":
            digest = self._signer_for_path(command[-1])
            return verify.CommandResult(
                command,
                0,
                f"Signer #1 certificate SHA-256 digest: {digest}\n",
            )
        if tool == "jarsigner":
            return verify.CommandResult(command, 0, "jar verified.\n")
        if tool == "java" and "dump" in command and "manifest" in command:
            return verify.CommandResult(
                command, 0, manifest_xml(verify.RELEASE_PACKAGE, ())
            )
        return verify.CommandResult(command, 1, "", "unexpected verification command")


def make_toolchain() -> verify.Toolchain:
    return verify.Toolchain(
        aapt2="aapt2",
        apksigner="apksigner",
        jarsigner="jarsigner",
        keytool="keytool",
        java="java",
        bundletool=("java", "-jar", "bundletool.jar"),
        issues=[],
    )


def create_repo(root: Path) -> Path:
    repo = root / "repo"
    (repo / "docs").mkdir(parents=True)
    (repo / "lib/features/whats_new/data").mkdir(parents=True)
    (repo / "android/app/libs").mkdir(parents=True)
    (repo / "pubspec.yaml").write_text(
        f"name: flick\nversion: {VERSION}+{VERSION_CODE}\n", encoding="utf-8"
    )
    (repo / f"docs/RELEASE_{VERSION}.md").write_text(
        f"# Flick {VERSION}\n\n"
        "A concise release summary for the Play listing and GitHub readers. "
        "It should be reviewed before publishing and should mention the main "
        "new playback and library improvements in this build.\n\n"
        "## Highlights\n\n- Something new.\n",
        encoding="utf-8",
    )
    (repo / "CHANGELOG.md").write_text(
        f"# Changelog\n\n## {VERSION} - 2026-12-26\n\n- Something new.\n",
        encoding="utf-8",
    )
    (repo / "lib/features/whats_new/data/changelog_data.dart").write_text(
        "const entries = [\n"
        f"  ChangelogEntry(version: '{VERSION}', date: '2026-12-26'),\n"
        "];\n",
        encoding="utf-8",
    )
    (repo / "android/key.properties").write_text(
        "storeFile=app/release.keystore\n"
        "storePassword=password\n"
        "keyAlias=flick\n"
        "keyPassword=password\n",
        encoding="utf-8",
    )
    (repo / "android/canary-key.properties").write_text(
        "storeFile=app/canary.keystore\n"
        "storePassword=password\n"
        "keyAlias=flicknightly\n"
        "keyPassword=password\n",
        encoding="utf-8",
    )
    (repo / "android/app/release.keystore").write_bytes(b"release keystore")
    (repo / "android/app/canary.keystore").write_bytes(b"canary keystore")
    (repo / "android/app/libs/discord_partner_sdk.aar").write_bytes(b"aar")
    ndk = root / "ndk"
    ndk.mkdir()
    (repo / "android/local.properties").write_text(
        f"sdk.dir={root / 'sdk'}\n"
        f"ndk.dir={ndk}\n"
        "discord.application.id=1234567890\n",
        encoding="utf-8",
    )
    return repo


class PrepareReleaseTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_parse_pubspec_version_accepts_release_and_prerelease(self) -> None:
        stable = prepare.parse_pubspec_version("name: flick\nversion: 0.25.0+37\n")
        self.assertEqual(stable.version, "0.25.0")
        self.assertEqual(stable.version_code, 37)
        self.assertFalse(stable.prerelease)
        self.assertEqual(stable.channel, "stable")
        beta = prepare.parse_pubspec_version(
            "name: flick\nversion: '0.25.0-beta.1+37' # comment\n"
        )
        self.assertEqual(beta.version, "0.25.0-beta.1")
        self.assertTrue(beta.prerelease)
        self.assertEqual(beta.channel, "beta")

    def test_parse_pubspec_version_rejects_invalid_values(self) -> None:
        for text in (
            "name: flick\n",
            "version: 0.25.0\n",
            "version: 0.25.0+0\n",
            "version: v0.25.0+1\n",
            "version: 0.25+1\n",
        ):
            with self.subTest(text=text), self.assertRaises(prepare.PrepareError):
                prepare.parse_pubspec_version(text)

    def test_plan_build_tasks_default_matrix_and_names(self) -> None:
        info = prepare.ReleaseInfo(VERSION, VERSION_CODE)
        tasks = prepare.plan_build_tasks(info, ("github", "play"), False)
        self.assertEqual([task["id"] for task in tasks], ["github-arm64", "github-universal", "play-aab"])
        arm64, universal, aab = tasks
        self.assertEqual(
            arm64["path"],
            "github/flick_0.25.0-beta.1-official-arm64-v8a.apk",
        )
        self.assertNotIn("full", Path(arm64["path"]).name)
        self.assertEqual(
            universal["path"],
            "github/flick_0.25.0-beta.1-official-full-universal.apk",
        )
        self.assertIn("full", Path(universal["path"]).name)
        self.assertIn("universal", Path(universal["path"]).name)
        self.assertEqual(arm64["abis"], ["arm64-v8a"])
        self.assertEqual(universal["abis"], ["arm64-v8a", "armeabi-v7a", "x86_64"])
        self.assertEqual(
            arm64["command"],
            [
                "flutter",
                "build",
                "apk",
                "--release",
                "--flavor",
                "full",
                "--target-platform",
                "android-arm64",
            ],
        )
        self.assertEqual(
            universal["command"][-1], "android-arm,android-arm64,android-x64"
        )
        self.assertEqual(aab["kind"], "aab")
        self.assertEqual(aab["flavor"], "play")
        self.assertEqual(
            aab["command"], ["flutter", "build", "appbundle", "--release", "--flavor", "play"]
        )
        for task in tasks:
            if "--target-platform" in task["command"]:
                target = task["command"][task["command"].index("--target-platform") + 1]
                for platform in target.split(","):
                    self.assertIn(platform, PLATFORM_ABIS)
            self.assertEqual(task["distribution"] in ("github", "play"), True)

    def test_plan_build_tasks_full_matrix_includes_validation_builds(self) -> None:
        info = prepare.ReleaseInfo(VERSION, VERSION_CODE)
        tasks = prepare.plan_build_tasks(info, ("github", "play"), True)
        by_id = {task["id"]: task for task in tasks}
        self.assertEqual(len(tasks), 7)
        for task_id in (
            "validation-play-arm64",
            "validation-play-universal",
            "validation-canary-arm64",
            "validation-full-nodiscord",
        ):
            self.assertIn(task_id, by_id)
            self.assertEqual(by_id[task_id]["distribution"], "validation")
        canary = by_id["validation-canary-arm64"]
        self.assertEqual(canary["expected_package"], verify.CANARY_PACKAGE)
        self.assertEqual(canary["expected_label"], "Flick Nightly")
        self.assertEqual(canary["signing_key"], "canary")
        self.assertEqual(canary["abis"], ["arm64-v8a"])
        nodiscord = by_id["validation-full-nodiscord"]
        self.assertFalse(nodiscord["discord_enabled"])
        self.assertIn("--android-project-arg=discord.application.id=0", nodiscord["command"])
        self.assertEqual(nodiscord["signing_key"], "release")
        self.assertEqual(nodiscord["expected_label"], "Flick")

    def test_write_release_checksums_separates_public_and_private_entries(self) -> None:
        release_dir = self.root / "release"
        artifacts = [
            {
                "path": "github/flick_0.25.0-beta.1-official-full-universal.apk",
                "sha256": "b" * 64,
                "distribution": "github",
            },
            {
                "path": "github/flick_0.25.0-beta.1-official-arm64-v8a.apk",
                "sha256": "a" * 64,
                "distribution": "github",
            },
            {
                "path": "play/flick_0.25.0-beta.1-official-play.aab",
                "sha256": "c" * 64,
                "distribution": "play",
            },
            {
                "path": "validation/canary-arm64-v8a.apk",
                "sha256": "d" * 64,
                "distribution": "validation",
            },
        ]
        paths = prepare.write_release_checksums(release_dir, artifacts)
        public_text = (release_dir / "github/SHA256SUMS").read_text(encoding="utf-8")
        private_text = (release_dir / "reports/checksums.sha256").read_text(encoding="utf-8")
        self.assertEqual(
            public_text.splitlines(),
            [
                f"{'a' * 64}  flick_0.25.0-beta.1-official-arm64-v8a.apk",
                f"{'b' * 64}  flick_0.25.0-beta.1-official-full-universal.apk",
            ],
        )
        self.assertEqual(
            private_text.splitlines(),
            [
                f"{'a' * 64}  github/flick_0.25.0-beta.1-official-arm64-v8a.apk",
                f"{'b' * 64}  github/flick_0.25.0-beta.1-official-full-universal.apk",
                f"{'c' * 64}  play/flick_0.25.0-beta.1-official-play.aab",
            ],
        )
        self.assertNotIn("validation/", private_text)
        self.assertIsNotNone(paths["public"])
        self.assertIsNotNone(paths["private"])

    def test_release_notes_conversion_and_play_draft(self) -> None:
        repo = create_repo(self.root)
        github_notes, current = prepare.build_github_release_notes(repo, VERSION)
        self.assertTrue(current)
        self.assertTrue(
            github_notes.startswith(
                f"![Flick {VERSION}](https://raw.githubusercontent.com/"
                "moss-apps/Flick/main/docs/release_post.png)\n\n"
                f"## Flick {VERSION}\n\n"
            )
        )
        self.assertIn("A concise release summary", github_notes)
        self.assertFalse(github_notes.startswith("# Flick"))

        info = prepare.ReleaseInfo(VERSION, VERSION_CODE)
        play_notes = prepare.build_play_release_notes(repo, info)
        self.assertIn("versionCode 37", play_notes)
        self.assertIn("Review before pasting", play_notes)
        self.assertIn("Upload only the play AAB", play_notes)
        self.assertIn("Do not resubmit All Files Access", play_notes)
        self.assertIn("A concise release summary", play_notes)

        (repo / f"docs/RELEASE_{VERSION}.md").unlink()
        missing_notes, current = prepare.build_github_release_notes(repo, VERSION)
        self.assertFalse(current)
        self.assertIn("release notes are missing", missing_notes)

    def test_default_host_checks_and_run_logs(self) -> None:
        identifiers = [check["id"] for check in prepare.default_host_checks()]
        self.assertEqual(
            identifiers,
            ["flutter-analyze", "flutter-test", "rust-test", "tool-tests"],
        )
        commands = [check["command"] for check in prepare.default_host_checks()]
        self.assertIn(
            ["flutter", "analyze", "--no-fatal-infos"],
            commands,
        )
        self.assertIn(
            ["cargo", "test", "--lib", "--manifest-path", "rust/Cargo.toml"],
            commands,
        )
        self.assertTrue(any("tool/tests" in " ".join(command) for command in commands))

        class HostRunner(verify.CommandRunner):
            def run(self, args, cwd=None, timeout=None):
                command = [str(arg) for arg in args]
                if command[0] == "fail":
                    return verify.CommandResult(command, 1, "", "boom\n")
                return verify.CommandResult(command, 0, "ok\n")

        logs = self.root / "logs"
        checks = prepare.run_host_checks(
            self.root,
            HostRunner(),  # type: ignore[arg-type]
            logs,
            commands=[
                {"id": "pass", "name": "Pass", "command": ["ok"]},
                {"id": "fail", "name": "Fail", "command": ["fail"]},
            ],
        )
        self.assertEqual(checks[0]["status"], "PASS")
        self.assertEqual(checks[1]["status"], "FAIL")
        self.assertIn("exit 1", checks[1]["detail"])
        self.assertIn("boom", checks[1]["detail"])
        self.assertTrue((logs / "pass.log").is_file())
        self.assertTrue((logs / "fail.log").is_file())

    def _run_release(
        self,
        *,
        channels=("github", "play"),
        full_matrix: bool = False,
        preflight_only: bool = False,
        tag_commit: str | None = None,
        fail_build: bool = False,
        dirty: bool = False,
        allow_dirty: bool = False,
    ) -> tuple[dict, FakeReleaseRunner, Path]:
        for child in ("repo", "artifacts", "ndk"):
            path = self.root / child
            if path.exists():
                shutil.rmtree(path)
        repo = create_repo(self.root)
        runner = FakeReleaseRunner(
            repo,
            tag_commit=tag_commit,
            fail_build=fail_build,
            dirty=dirty,
        )
        artifacts = self.root / "artifacts"
        result = prepare.prepare_release(
            repo_root=repo,
            artifacts_dir=artifacts,
            channels=channels,
            full_matrix=full_matrix,
            preflight_only=preflight_only,
            allow_dirty=allow_dirty,
            runner=runner,
            toolchain=make_toolchain(),
            env={"ANDROID_NDK_HOME": str(self.root / "ndk"), "PATH": "/usr/bin"},
            host_commands=[
                {"id": "fake-host", "name": "Fake host check", "command": ["fake-host-check"]}
            ],
            which=lambda name, path=None: name,
            now="2026-01-01T00:00:00+00:00",
            free_bytes=prepare.MIN_FREE_BYTES,
        )
        return result, runner, artifacts

    def test_prepare_release_end_to_end_and_private_archive(self) -> None:
        result, runner, artifacts = self._run_release()
        self.assertEqual(result["exit_code"], 0, result.get("failure_detail"))
        repo = self.root / "repo"
        release_dir = repo / "build/releases" / VERSION
        self.assertEqual(result["release_dir"], release_dir)

        arm64_name, universal_name = verify.expected_github_names(VERSION)
        self.assertTrue((release_dir / "github" / arm64_name).is_file())
        self.assertTrue((release_dir / "github" / universal_name).is_file())
        aab_path = release_dir / "play" / f"flick_{VERSION}-official-play.aab"
        self.assertTrue(aab_path.is_file())
        self.assertFalse((release_dir / "validation").exists())

        public_lines = (release_dir / "github/SHA256SUMS").read_text(encoding="utf-8").splitlines()
        self.assertEqual(len(public_lines), 2)
        self.assertFalse(any("play.aab" in line for line in public_lines))
        private_lines = (release_dir / "reports/checksums.sha256").read_text(
            encoding="utf-8"
        ).splitlines()
        self.assertEqual(len(private_lines), 3)
        self.assertTrue(any("play/"+aab_path.name in line for line in private_lines))

        manifest = json.loads(
            (release_dir / "reports/build-manifest.json").read_text(encoding="utf-8")
        )
        self.assertEqual(manifest["source"]["commit"], COMMIT)
        self.assertEqual(manifest["release"]["version"], VERSION)
        self.assertEqual(manifest["release"]["version_code"], VERSION_CODE)
        self.assertEqual(manifest["scope"]["channels"], ["github", "play"])
        self.assertFalse(manifest["scope"]["full_matrix"])
        self.assertEqual(len(manifest["artifacts"]), 3)
        for entry in manifest["artifacts"]:
            self.assertEqual(entry["verification_status"], "PASS")
            self.assertIn("metadata", entry)
            self.assertEqual(entry["sha256"], entry["sha256"].lower())
        self.assertEqual(manifest["verification"]["status"], "PASS")

        verification = json.loads(
            (release_dir / "reports/verification.json").read_text(encoding="utf-8")
        )
        self.assertEqual(verification["status"], "PASS")
        self.assertEqual(verification["summary"]["artifacts"], 3)
        self.assertEqual(verification["summary"]["checks_failed"], 0)

        summary = (release_dir / "reports/release-summary.md").read_text(encoding="utf-8")
        self.assertIn("Publish status:** NOT READY TO PUBLISH", summary)
        self.assertIn("Automated checks:** PASS", summary)
        self.assertIn("Full validation matrix was not run", summary)
        self.assertIn("GitHub Releases manually", summary)
        self.assertIn("Google Play manually", summary)
        self.assertIn("Do not resubmit All Files Access", summary)

        github_notes = (release_dir / "notes/github-release.md").read_text(encoding="utf-8")
        self.assertIn("## Flick " + VERSION, github_notes)
        self.assertTrue(github_notes.startswith("![Flick "))
        play_notes = (release_dir / "notes/play-release.txt").read_text(encoding="utf-8")
        self.assertIn("Google Play release notes draft", play_notes)

        archive = artifacts / VERSION / SHORT_COMMIT
        self.assertEqual(result["archive"]["path_absolute"], str(archive))
        self.assertEqual(result["archive"]["status"], "PASS")
        self.assertTrue((archive / "mapping/fullRelease-mapping.txt").is_file())
        self.assertTrue((archive / "mapping/playRelease-mapping.txt").is_file())
        for abi, triple in TARGETS.items():
            self.assertTrue(
                (archive / "symbols" / abi / "librust_lib_flick_player.so").is_file()
            )
            self.assertTrue(
                (
                    repo
                    / "build/rust_lib_flick_player/build"
                    / triple
                    / "release/librust_lib_flick_player.so"
                ).is_file()
            )
        self.assertTrue(
            (archive / "symbols/native-debug-symbols/fullRelease.zip").is_file()
        )
        self.assertTrue(
            (archive / "symbols/native-debug-symbols/playRelease.zip").is_file()
        )
        self.assertTrue((archive / "builds/github" / arm64_name).is_file())
        self.assertTrue((archive / "builds/play" / aab_path.name).is_file())
        archive_manifest = json.loads(
            (archive / "build-manifest.json").read_text(encoding="utf-8")
        )
        self.assertEqual(archive_manifest["archive"]["status"], "PASS")

        # Build commands use valid Flutter target-platform tokens and are sequential.
        self.assertEqual(len(runner.build_commands), 3)
        self.assertEqual(
            [command[command.index("--flavor") + 1] for command in runner.build_commands],
            ["full", "full", "play"],
        )
        for command in runner.build_commands:
            if "--target-platform" in command:
                self.assertNotIn("android", command[command.index("--target-platform") + 1].split(","))

    def test_prepare_release_full_matrix_includes_validation_artifacts(self) -> None:
        result, _, artifacts = self._run_release(full_matrix=True)
        self.assertEqual(result["exit_code"], 0, result.get("failure_detail"))
        release_dir = self.root / "repo/build/releases" / VERSION
        manifest = json.loads(
            (release_dir / "reports/build-manifest.json").read_text(encoding="utf-8")
        )
        self.assertEqual(len(manifest["artifacts"]), 7)
        self.assertTrue(manifest["scope"]["full_matrix"])
        validation_ids = {
            artifact["id"]
            for artifact in manifest["artifacts"]
            if artifact["distribution"] == "validation"
        }
        self.assertEqual(
            validation_ids,
            {
                "validation-play-arm64",
                "validation-play-universal",
                "validation-canary-arm64",
                "validation-full-nodiscord",
            },
        )
        canary = [
            artifact
            for artifact in manifest["artifacts"]
            if artifact["id"] == "validation-canary-arm64"
        ][0]
        self.assertEqual(canary["verification_status"], "PASS")
        self.assertEqual(canary["metadata"]["package"], verify.CANARY_PACKAGE)
        self.assertEqual(canary["metadata"]["label"], "Flick Nightly")
        self.assertEqual(canary["metadata"]["signer_sha256"], CANARY_SIGNER)

        private_lines = (release_dir / "reports/checksums.sha256").read_text(
            encoding="utf-8"
        ).splitlines()
        self.assertEqual(len(private_lines), 3)
        self.assertFalse(any("validation/" in line for line in private_lines))
        public_lines = (release_dir / "github/SHA256SUMS").read_text(
            encoding="utf-8"
        ).splitlines()
        self.assertEqual(len(public_lines), 2)
        summary = (release_dir / "reports/release-summary.md").read_text(encoding="utf-8")
        self.assertIn("Validation matrix:** full", summary)
        self.assertNotIn("Full validation matrix was not run", summary)
        archive = artifacts / VERSION / SHORT_COMMIT
        self.assertTrue((archive / "mapping/canaryRelease-mapping.txt").is_file())
        self.assertTrue((archive / "builds/validation/canary-arm64-v8a.apk").is_file())
        self.assertTrue(
            (archive / "symbols/native-debug-symbols/canaryRelease.zip").is_file()
        )

    def test_prepare_release_partial_scope_and_preflight_only(self) -> None:
        preflight, runner, _ = self._run_release(preflight_only=True)
        self.assertEqual(preflight["exit_code"], 0)
        self.assertEqual(runner.build_commands, [])
        self.assertFalse((self.root / "repo/build/releases").exists())

        partial, _, artifacts = self._run_release(channels=("github",))
        self.assertEqual(partial["exit_code"], 0)
        release_dir = self.root / "repo/build/releases" / VERSION
        self.assertTrue((release_dir / "github/SHA256SUMS").is_file())
        self.assertFalse((release_dir / "play").exists())
        self.assertEqual(
            len((release_dir / "reports/checksums.sha256").read_text(encoding="utf-8").splitlines()),
            2,
        )
        summary = (release_dir / "reports/release-summary.md").read_text(encoding="utf-8")
        self.assertIn("Partial build scope selected", summary)
        self.assertTrue((artifacts / VERSION / SHORT_COMMIT).is_dir())

    def test_prepare_release_tag_mismatch_is_not_build_blocking(self) -> None:
        result, runner, _ = self._run_release(tag_commit="b" * 40)
        self.assertEqual(result["exit_code"], 1)
        self.assertEqual(len(runner.build_commands), 3)
        release_dir = self.root / "repo/build/releases" / VERSION
        summary = (release_dir / "reports/release-summary.md").read_text(encoding="utf-8")
        self.assertIn("Automated checks:** FAIL", summary)
        self.assertIn("Resolve the `" + VERSION + "` tag", summary)
        self.assertEqual(result["verification"]["status"], "PASS")

    def test_prepare_release_build_failure_writes_summary(self) -> None:
        result, _, _ = self._run_release(fail_build=True)
        self.assertEqual(result["exit_code"], 1)
        self.assertIn("build task github-arm64 failed", result["failure_detail"])
        release_dir = self.root / "repo/build/releases" / VERSION
        summary = (release_dir / "reports/release-summary.md").read_text(encoding="utf-8")
        self.assertIn("build task github-arm64 failed", summary)
        self.assertIn("NOT READY TO PUBLISH", summary)
        self.assertTrue((release_dir / "reports/logs/build-github-arm64.log").is_file())
        self.assertIsNone(result["verification"])

    def test_dirty_tree_blocks_without_flag_and_warns_with_flag(self) -> None:
        blocked, runner, _ = self._run_release(dirty=True)
        self.assertEqual(blocked["exit_code"], 1)
        self.assertIn("blocking preflight failures", blocked["failure_detail"])
        self.assertEqual(runner.build_commands, [])
        self.assertIsNone(blocked["summary_path"])

        allowed, runner, _ = self._run_release(dirty=True, allow_dirty=True)
        self.assertEqual(allowed["exit_code"], 0, allowed.get("failure_detail"))
        self.assertEqual(len(runner.build_commands), 3)
        dirty_check = [
            check for check in allowed["preflight"] if check["name"] == "Git working tree clean"
        ][0]
        self.assertEqual(dirty_check["status"], "WARN")
        summary_path = allowed["summary_path"]
        self.assertIsNotNone(summary_path)
        summary = Path(summary_path).read_text(encoding="utf-8")
        self.assertIn("Working tree dirty:** yes", summary)


if __name__ == "__main__":
    unittest.main()

#!/usr/bin/env python3
"""Prepare a Flick release locally without uploading or tagging anything.

The orchestrator validates the source tree and build environment, runs host
checks, builds staged GitHub APKs and the Google Play AAB (plus an optional
validation matrix), verifies every artifact, writes destination-specific
checksums and release notes, archives private R8 mappings/native symbols, and
produces a release readiness report.

Usage:
    python3 tool/prepare_release.py
    python3 tool/prepare_release.py --preflight
    python3 tool/prepare_release.py --github-only
    python3 tool/prepare_release.py --play-only
    python3 tool/prepare_release.py --full-matrix
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Mapping, Sequence

from verify_release import (
    CANARY_PACKAGE,
    RELEASE_PACKAGE,
    CommandRunner,
    Toolchain,
    VerificationError,
    discover_toolchain,
    expected_github_names,
    keystore_sha256,
    normalize_sha256,
    read_properties,
    sha256_file,
    verify_release_directory,
)

SCHEMA_VERSION = 1
SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_REPO_ROOT = SCRIPT_DIR.parent
DEFAULT_ARTIFACTS_DIR = Path.home() / "flick-release-artifacts"

RELEASE_KEY_PROPERTIES = Path("android/key.properties")
CANARY_KEY_PROPERTIES = Path("android/canary-key.properties")
DISCORD_AAR = Path("android/app/libs/discord_partner_sdk.aar")
LOCAL_PROPERTIES = Path("android/local.properties")

MIN_FREE_BYTES = 8 * 1024 * 1024 * 1024

RUST_TARGETS = {
    "arm64-v8a": "aarch64-linux-android",
    "armeabi-v7a": "armv7-linux-androideabi",
    "x86_64": "x86_64-linux-android",
}

SEMVER_VERSION_RE = re.compile(
    r"^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)"
    r"(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$"
)
TAG_RE = re.compile(
    r"^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)"
    r"(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$"
)


class PrepareError(Exception):
    """User-facing release preparation failure."""


@dataclass(frozen=True)
class ReleaseInfo:
    version: str
    version_code: int

    @property
    def prerelease(self) -> bool:
        return "-" in self.version

    @property
    def channel(self) -> str:
        return "beta" if self.prerelease else "stable"


def parse_pubspec_version(text: str) -> ReleaseInfo:
    """Read and validate ``version: <semver>+<versionCode>`` from a pubspec."""
    match = re.search(
        r"^version:\s*['\"]?([^\s'\"#]+)['\"]?\s*(?:#.*)?$",
        text,
        re.MULTILINE,
    )
    if not match:
        raise PrepareError("pubspec.yaml has no version line")
    raw = match.group(1)
    if "+" not in raw:
        raise PrepareError(
            f"pubspec version {raw!r} must include +<build-number>"
        )
    version, build = raw.rsplit("+", 1)
    if not SEMVER_VERSION_RE.match(version):
        raise PrepareError(f"pubspec version {version!r} is not valid semver")
    if not build.isdigit() or int(build) <= 0:
        raise PrepareError(f"pubspec build number {build!r} must be a positive integer")
    return ReleaseInfo(version=version, version_code=int(build))


def read_release_info(repo_root: Path) -> ReleaseInfo:
    pubspec = repo_root / "pubspec.yaml"
    if not pubspec.is_file():
        raise PrepareError(f"pubspec.yaml not found in {repo_root}")
    return parse_pubspec_version(pubspec.read_text(encoding="utf-8"))


def read_signing_config(repo_root: Path, key_name: str) -> dict[str, Any]:
    """Read release/canary key properties and resolve the keystore path."""
    properties_path = (
        repo_root / (RELEASE_KEY_PROPERTIES if key_name == "release" else CANARY_KEY_PROPERTIES)
    )
    if not properties_path.is_file():
        raise PrepareError(f"{key_name} signing properties not found: {properties_path}")
    properties = read_properties(properties_path)
    missing = [
        key
        for key in ("storeFile", "storePassword", "keyAlias", "keyPassword")
        if not properties.get(key)
    ]
    if missing:
        raise PrepareError(
            f"{properties_path} is missing required properties: {', '.join(missing)}"
        )
    store_file = Path(properties["storeFile"]).expanduser()
    if not store_file.is_absolute():
        store_file = (repo_root / "android" / store_file).resolve()
    if not store_file.is_file():
        raise PrepareError(f"{key_name} keystore not found: {store_file}")
    return {
        "properties_path": properties_path,
        "keystore_path": store_file,
        "store_password": properties["storePassword"],
        "key_alias": properties["keyAlias"],
        "key_password": properties["keyPassword"],
    }


def _git(
    repo_root: Path,
    runner: CommandRunner,
    args: Sequence[str],
    timeout: int = 30,
) -> Any:
    return runner.run(["git", *args], cwd=repo_root, timeout=timeout)


def collect_git_state(
    repo_root: Path, info: ReleaseInfo, runner: CommandRunner
) -> dict[str, Any]:
    """Collect source identity and release-readiness tag/version checks."""
    commit_result = _git(repo_root, runner, ["rev-parse", "HEAD"])
    if not commit_result.ok:
        raise PrepareError(
            "cannot read git HEAD: "
            f"{(commit_result.stderr or commit_result.stdout).strip()}"
        )
    commit = commit_result.stdout.strip()
    if not commit:
        raise PrepareError("git rev-parse HEAD returned empty output")
    short_result = _git(repo_root, runner, ["rev-parse", "--short", "HEAD"])
    short_commit = short_result.stdout.strip() if short_result.ok else commit[:7]
    branch_result = _git(repo_root, runner, ["branch", "--show-current"])
    if branch_result.ok and branch_result.stdout.strip():
        branch = branch_result.stdout.strip()
    else:
        fallback = _git(repo_root, runner, ["rev-parse", "--abbrev-ref", "HEAD"])
        branch = fallback.stdout.strip() if fallback.ok else "unknown"
    status_result = _git(repo_root, runner, ["status", "--porcelain"])
    dirty = bool(status_result.stdout.strip()) if status_result.ok else True

    local_tag = _git(
        repo_root,
        runner,
        ["rev-parse", "-q", "--verify", f"refs/tags/{info.version}^{{commit}}"],
    )
    local_commit = local_tag.stdout.strip() if local_tag.ok and local_tag.stdout.strip() else None
    remote_commit: str | None = None
    remote_error: str | None = None
    remote = _git(
        repo_root,
        runner,
        [
            "ls-remote",
            "--tags",
            "origin",
            f"refs/tags/{info.version}",
            f"refs/tags/{info.version}^{{}}",
        ],
        timeout=15,
    )
    if remote.ok:
        direct_commit: str | None = None
        peeled_commit: str | None = None
        for line in remote.stdout.splitlines():
            parts = line.split()
            if len(parts) != 2:
                continue
            sha, ref = parts
            if ref == f"refs/tags/{info.version}":
                direct_commit = sha
            elif ref == f"refs/tags/{info.version}^{{}}":
                peeled_commit = sha
        remote_commit = peeled_commit or direct_commit
    else:
        remote_error = (remote.stderr or remote.stdout).strip() or f"git ls-remote exited {remote.returncode}"

    tag_commits = {value for value in (local_commit, remote_commit) if value}
    if tag_commits:
        if tag_commits == {commit}:
            tag_check = {
                "status": "PASS",
                "detail": (
                    f"tag {info.version} matches HEAD {short_commit}"
                    + (
                        f" (remote lookup unavailable: {remote_error})"
                        if remote_error
                        else ""
                    )
                ),
            }
        else:
            details = [
                f"HEAD is {short_commit}",
                f"local tag is {local_commit[:7] if local_commit else 'absent'}",
                f"remote tag is {remote_commit[:7] if remote_commit else 'absent'}",
            ]
            if remote_error:
                details.append(f"remote lookup failed: {remote_error}")
            tag_check = {
                "status": "FAIL",
                "detail": (
                    f"tag {info.version} does not match HEAD ("
                    + ", ".join(details)
                    + ")"
                ),
            }
    else:
        detail = f"tag {info.version} does not exist yet"
        if remote_error:
            detail += f"; remote lookup failed: {remote_error}"
        tag_check = {"status": "WARN", "detail": detail}

    main_check: dict[str, str] | None = None
    for ref in ("origin/main", "main"):
        ref_result = _git(repo_root, runner, ["rev-parse", "--verify", "--quiet", ref])
        if not ref_result.ok:
            continue
        ancestor = _git(repo_root, runner, ["merge-base", "--is-ancestor", "HEAD", ref])
        if ancestor.ok:
            main_check = {"status": "PASS", "detail": f"HEAD is included in {ref}"}
        else:
            main_check = {
                "status": "WARN",
                "detail": f"HEAD is not merged into {ref}; merge before publishing",
            }
        break
    if main_check is None:
        main_check = {
            "status": "WARN",
            "detail": "no local main/origin-main ref available to check merge status",
        }

    tags_result = _git(repo_root, runner, ["tag", "--list"])
    highest_code = 0
    highest_tag: str | None = None
    if tags_result.ok:
        for tag in tags_result.stdout.splitlines():
            tag = tag.strip()
            if not tag or tag == info.version or not TAG_RE.match(tag):
                continue
            show = _git(repo_root, runner, ["show", f"{tag}:pubspec.yaml"], timeout=15)
            if not show.ok:
                continue
            try:
                previous = parse_pubspec_version(show.stdout)
            except PrepareError:
                continue
            if previous.version_code > highest_code:
                highest_code = previous.version_code
                highest_tag = tag
    if highest_tag is None:
        version_code_check = {
            "status": "PASS",
            "detail": f"no prior semver release tag with a versionCode found (current {info.version_code})",
        }
    elif highest_code >= info.version_code:
        version_code_check = {
            "status": "FAIL",
            "detail": (
                f"{highest_tag} already uses versionCode {highest_code}; "
                f"current build {info.version_code} must be higher"
            ),
        }
    else:
        version_code_check = {
            "status": "PASS",
            "detail": f"versionCode {info.version_code} > {highest_tag} ({highest_code})",
        }

    return {
        "commit": commit,
        "short_commit": short_commit,
        "branch": branch,
        "dirty": dirty,
        "tag": tag_check,
        "main": main_check,
        "version_code": version_code_check,
    }


def release_notes_check(repo_root: Path, info: ReleaseInfo) -> dict[str, Any]:
    release_doc = repo_root / "docs" / f"RELEASE_{info.version}.md"
    changelog = repo_root / "CHANGELOG.md"
    whats_new = repo_root / "lib/features/whats_new/data/changelog_data.dart"
    missing: list[str] = []
    if not release_doc.is_file() or not release_doc.read_text(encoding="utf-8").strip():
        missing.append(str(release_doc.relative_to(repo_root)))
    if not changelog.is_file() or not re.search(
        rf"^##\s+{re.escape(info.version)}\b",
        changelog.read_text(encoding="utf-8"),
        re.MULTILINE,
    ):
        missing.append(f"CHANGELOG.md section for {info.version}")
    if not whats_new.is_file() or not re.search(
        rf"version:\s*['\"]{re.escape(info.version)}['\"]",
        whats_new.read_text(encoding="utf-8"),
    ):
        missing.append(f"What's New entry for {info.version}")
    if missing:
        return {
            "status": "WARN",
            "detail": "missing " + "; ".join(missing),
        }
    return {
        "status": "PASS",
        "detail": "release notes, CHANGELOG, and in-app What's New entry present",
    }


def _find_command(which: Any, name: str, env: Mapping[str, str]) -> str | None:
    path = env.get("PATH")
    try:
        return which(name, path=path)
    except TypeError:
        return which(name)


def _has_android_ndk(repo_root: Path, env: Mapping[str, str]) -> bool:
    for variable in ("ANDROID_NDK_HOME", "ANDROID_NDK_ROOT"):
        value = env.get(variable)
        if value and Path(value).expanduser().is_dir():
            return True
    local_properties = read_properties(repo_root / LOCAL_PROPERTIES)
    ndk_dir = local_properties.get("ndk.dir")
    if ndk_dir and Path(ndk_dir).expanduser().is_dir():
        return True
    sdk = (
        env.get("ANDROID_HOME")
        or env.get("ANDROID_SDK_ROOT")
        or local_properties.get("sdk.dir")
    )
    if sdk:
        ndk_root = Path(sdk).expanduser() / "ndk"
        if ndk_root.is_dir() and any(path.is_dir() for path in ndk_root.iterdir()):
            return True
    return False


def _preflight_signing(
    repo_root: Path,
    key_name: str,
    toolchain: Toolchain,
    runner: CommandRunner,
) -> tuple[dict[str, Any], str | None]:
    try:
        config = read_signing_config(repo_root, key_name)
        signer = keystore_sha256(
            toolchain,
            config["keystore_path"],
            config["store_password"],
            config["key_alias"],
            runner,
        )
    except (PrepareError, VerificationError) as exc:
        return (
            {
                "name": f"{key_name.title()} keystore",
                "status": "FAIL",
                "detail": str(exc),
                "blocks_build": True,
            },
            None,
        )
    return (
        {
            "name": f"{key_name.title()} keystore",
            "status": "PASS",
            "detail": f"{config['keystore_path'].name} certificate {signer}",
            "blocks_build": True,
        },
        signer,
    )


def run_preflight(
    repo_root: Path,
    info: ReleaseInfo,
    runner: CommandRunner,
    toolchain: Toolchain,
    env: Mapping[str, str] | None = None,
    which: Any = shutil.which,
    allow_dirty: bool = False,
    full_matrix: bool = False,
    free_bytes: int | None = None,
) -> tuple[list[dict[str, Any]], dict[str, Any]]:
    """Run all preflight checks and return checks plus build context."""
    environment = os.environ if env is None else env
    checks: list[dict[str, Any]] = []
    context: dict[str, Any] = {
        "git": {},
        "signers": {},
        "toolchain": toolchain,
    }

    checks.append(
        {
            "name": "Pubspec version/build",
            "status": "PASS",
            "detail": f"{info.version} (versionCode {info.version_code})",
            "blocks_build": True,
        }
    )

    try:
        git_state = collect_git_state(repo_root, info, runner)
    except PrepareError as exc:
        checks.append(
            {
                "name": "Git repository",
                "status": "FAIL",
                "detail": str(exc),
                "blocks_build": True,
            }
        )
        git_state = {}
    else:
        context["git"] = git_state
        if git_state["dirty"]:
            if allow_dirty:
                checks.append(
                    {
                        "name": "Git working tree clean",
                        "status": "WARN",
                        "detail": "working tree is dirty (allowed for local-only staging via --allow-dirty)",
                        "blocks_build": False,
                    }
                )
            else:
                checks.append(
                    {
                        "name": "Git working tree clean",
                        "status": "FAIL",
                        "detail": "working tree has uncommitted changes; commit or use --allow-dirty for local-only staging",
                        "blocks_build": True,
                    }
                )
        else:
            checks.append(
                {
                    "name": "Git working tree clean",
                    "status": "PASS",
                    "detail": "clean",
                    "blocks_build": True,
                }
            )
        checks.append(
            {
                "name": "Release tag matches source",
                "status": git_state["tag"]["status"],
                "detail": git_state["tag"]["detail"],
                "blocks_build": False,
            }
        )
        checks.append(
            {
                "name": "Source merged into main",
                "status": git_state["main"]["status"],
                "detail": git_state["main"]["detail"],
                "blocks_build": False,
            }
        )
        checks.append(
            {
                "name": "Version code greater than previous releases",
                "status": git_state["version_code"]["status"],
                "detail": git_state["version_code"]["detail"],
                "blocks_build": git_state["version_code"]["status"] == "FAIL",
            }
        )

    signing_check, release_signer = _preflight_signing(
        repo_root, "release", toolchain, runner
    )
    checks.append(signing_check)
    if release_signer:
        context["signers"]["release"] = release_signer
    if full_matrix:
        canary_check, canary_signer = _preflight_signing(
            repo_root, "canary", toolchain, runner
        )
        canary_check["name"] = "Canary keystore (validation builds)"
        checks.append(canary_check)
        if canary_signer:
            context["signers"]["canary"] = canary_signer

    discord_aar = repo_root / DISCORD_AAR
    local_properties = read_properties(repo_root / LOCAL_PROPERTIES)
    discord_id = local_properties.get("discord.application.id", "").strip()
    discord_problems: list[str] = []
    if not discord_aar.is_file():
        discord_problems.append(f"missing {DISCORD_AAR}")
    if not discord_id.isdigit() or int(discord_id) <= 0:
        discord_problems.append(
            "android/local.properties has no positive discord.application.id"
        )
    checks.append(
        {
            "name": "Discord SDK & application ID",
            "status": "FAIL" if discord_problems else "PASS",
            "detail": "; ".join(discord_problems) if discord_problems else f"AAR present, id {discord_id}",
            "blocks_build": True,
        }
    )

    environment_problems = list(toolchain.issues)
    if not _has_android_ndk(repo_root, environment):
        environment_problems.append(
            "Android NDK not found (set ANDROID_NDK_HOME or install an NDK under the SDK)"
        )
    checks.append(
        {
            "name": "Android SDK / NDK / Java / bundletool",
            "status": "FAIL" if environment_problems else "PASS",
            "detail": "; ".join(environment_problems) if environment_problems else "ok",
            "blocks_build": True,
        }
    )

    missing_commands = [
        command
        for command in ("flutter", "cargo", "rustc", "git")
        if _find_command(which, command, environment) is None
    ]
    checks.append(
        {
            "name": "Required host commands",
            "status": "FAIL" if missing_commands else "PASS",
            "detail": (
                "missing: " + ", ".join(missing_commands)
                if missing_commands
                else "flutter, cargo, rustc, git found"
            ),
            "blocks_build": True,
        }
    )

    try:
        available = (
            free_bytes
            if free_bytes is not None
            else shutil.disk_usage(repo_root).free
        )
    except OSError as exc:
        checks.append(
            {
                "name": "Free disk space",
                "status": "FAIL",
                "detail": f"cannot inspect disk space: {exc}",
                "blocks_build": True,
            }
        )
    else:
        checks.append(
            {
                "name": "Free disk space",
                "status": "PASS" if available >= MIN_FREE_BYTES else "FAIL",
                "detail": f"{available / (1024 ** 3):.1f} GiB free (need >= 8 GiB)",
                "blocks_build": True,
            }
        )

    notes = release_notes_check(repo_root, info)
    checks.append(
        {
            "name": "Release notes & changelog current",
            "status": notes["status"],
            "detail": notes["detail"],
            "blocks_build": False,
        }
    )
    return checks, context


def plan_build_tasks(
    info: ReleaseInfo,
    channels: Sequence[str],
    full_matrix: bool,
) -> list[dict[str, Any]]:
    """Return the sequential build matrix for the selected channels."""
    tasks: list[dict[str, Any]] = []

    def add_task(
        task_id: str,
        flavor: str,
        kind: str,
        distribution: str,
        target_platforms: Sequence[str],
        abis: Sequence[str],
        discord_enabled: bool,
        signing_key: str,
        package: str,
        label: str,
        source_rel: str,
        dest_rel: str,
        purpose: str,
    ) -> None:
        target = ",".join(target_platforms)
        if kind == "apk":
            command = [
                "flutter",
                "build",
                "apk",
                "--release",
                "--flavor",
                flavor,
                "--target-platform",
                target,
            ]
        else:
            command = ["flutter", "build", "appbundle", "--release", "--flavor", flavor]
        if not discord_enabled:
            command.append("--android-project-arg=discord.application.id=0")
        tasks.append(
            {
                "id": task_id,
                "flavor": flavor,
                "kind": kind,
                "distribution": distribution,
                "target_platforms": list(target_platforms),
                "abis": sorted(abis),
                "discord_enabled": discord_enabled,
                "signing_key": signing_key,
                "expected_package": package,
                "expected_label": label,
                "source": source_rel,
                "path": dest_rel,
                "command": command,
                "purpose": purpose,
            }
        )

    universal_platforms = ["android-arm", "android-arm64", "android-x64"]
    universal_abis = ["armeabi-v7a", "arm64-v8a", "x86_64"]

    if "github" in channels:
        arm64_name, universal_name = expected_github_names(info.version)
        add_task(
            "github-arm64",
            "full",
            "apk",
            "github",
            ["android-arm64"],
            ["arm64-v8a"],
            True,
            "release",
            RELEASE_PACKAGE,
            "Flick",
            "build/app/outputs/flutter-apk/app-full-release.apk",
            f"github/{arm64_name}",
            "Primary GitHub download for arm64-v8a devices",
        )
        add_task(
            "github-universal",
            "full",
            "apk",
            "github",
            universal_platforms,
            universal_abis,
            True,
            "release",
            RELEASE_PACKAGE,
            "Flick",
            "build/app/outputs/flutter-apk/app-full-release.apk",
            f"github/{universal_name}",
            "Universal GitHub fallback for non-arm64 and older updater clients",
        )

    if "play" in channels:
        add_task(
            "play-aab",
            "play",
            "aab",
            "play",
            universal_platforms,
            universal_abis,
            True,
            "release",
            RELEASE_PACKAGE,
            "Flick",
            "build/app/outputs/bundle/playRelease/app-play-release.aab",
            f"play/flick_{info.version}-official-play.aab",
            "Google Play upload bundle (play flavor)",
        )

    if full_matrix:
        add_task(
            "validation-play-arm64",
            "play",
            "apk",
            "validation",
            ["android-arm64"],
            ["arm64-v8a"],
            True,
            "release",
            RELEASE_PACKAGE,
            "Flick",
            "build/app/outputs/flutter-apk/app-play-release.apk",
            "validation/play-arm64-v8a.apk",
            "Play flavor arm64 smoke-test APK",
        )
        add_task(
            "validation-play-universal",
            "play",
            "apk",
            "validation",
            universal_platforms,
            universal_abis,
            True,
            "release",
            RELEASE_PACKAGE,
            "Flick",
            "build/app/outputs/flutter-apk/app-play-release.apk",
            "validation/play-universal.apk",
            "Play flavor universal ABI compatibility APK",
        )
        add_task(
            "validation-canary-arm64",
            "canary",
            "apk",
            "validation",
            ["android-arm64"],
            ["arm64-v8a"],
            True,
            "canary",
            CANARY_PACKAGE,
            "Flick Nightly",
            "build/app/outputs/flutter-apk/app-canary-release.apk",
            "validation/canary-arm64-v8a.apk",
            "Flick Nightly isolation smoke-test APK",
        )
        add_task(
            "validation-full-nodiscord",
            "full",
            "apk",
            "validation",
            ["android-arm64"],
            ["arm64-v8a"],
            False,
            "release",
            RELEASE_PACKAGE,
            "Flick",
            "build/app/outputs/flutter-apk/app-full-release.apk",
            "validation/full-arm64-v8a-nodiscord.apk",
            "Full flavor Discord-disabled validation APK",
        )
    return tasks


def default_host_checks() -> list[dict[str, Any]]:
    return [
        {
            "id": "flutter-analyze",
            "name": "Flutter analyze",
            "command": ["flutter", "analyze", "--no-fatal-infos"],
        },
        {
            "id": "flutter-test",
            "name": "Flutter tests",
            "command": ["flutter", "test"],
        },
        {
            "id": "rust-test",
            "name": "Rust lib tests",
            "command": ["cargo", "test", "--lib", "--manifest-path", "rust/Cargo.toml"],
        },
        {
            "id": "tool-tests",
            "name": "Tooling tests",
            "command": [
                sys.executable,
                "-m",
                "unittest",
                "discover",
                "-s",
                "tool/tests",
            ],
        },
    ]


def run_host_checks(
    repo_root: Path,
    runner: CommandRunner,
    log_dir: Path | None = None,
    commands: Sequence[Mapping[str, Any]] | None = None,
    timeout: int = 1800,
) -> list[dict[str, Any]]:
    checks: list[dict[str, Any]] = []
    if log_dir is not None:
        log_dir.mkdir(parents=True, exist_ok=True)
    for spec in commands if commands is not None else default_host_checks():
        command = [str(part) for part in spec["command"]]
        started = time.monotonic()
        result = runner.run(command, cwd=repo_root, timeout=timeout)
        duration = time.monotonic() - started
        log_path: str | None = None
        if log_dir is not None:
            target = log_dir / f"{spec['id']}.log"
            target.write_text(
                f"$ {' '.join(command)}\n"
                f"exit={result.returncode}\n"
                f"--- stdout ---\n{result.stdout}\n"
                f"--- stderr ---\n{result.stderr}\n",
                encoding="utf-8",
            )
            log_path = str(target)
        tail = (result.stderr or result.stdout).strip().splitlines()
        detail = f"exit {result.returncode}, {duration:.1f}s"
        if not result.ok and tail:
            detail += f": {tail[-1]}"
        checks.append(
            {
                "id": spec["id"],
                "name": spec["name"],
                "command": " ".join(command),
                "status": "PASS" if result.ok else "FAIL",
                "detail": detail,
                "returncode": result.returncode,
                "duration_seconds": round(duration, 1),
                "log": log_path,
            }
        )
    return checks


def execute_builds(
    repo_root: Path,
    release_dir: Path,
    work_dir: Path,
    tasks: Sequence[Mapping[str, Any]],
    signers: Mapping[str, str],
    runner: CommandRunner,
    log_dir: Path,
) -> list[dict[str, Any]]:
    """Build each task sequentially and immediately stage its output."""
    artifacts: list[dict[str, Any]] = []
    log_dir.mkdir(parents=True, exist_ok=True)
    (work_dir / "mapping").mkdir(parents=True, exist_ok=True)
    (work_dir / "native-debug-symbols").mkdir(parents=True, exist_ok=True)
    for task in tasks:
        command = [str(part) for part in task["command"]]
        source = repo_root / str(task["source"])
        if source.exists():
            source.unlink()
        result = runner.run(command, cwd=repo_root)
        (log_dir / f"build-{task['id']}.log").write_text(
            f"$ {' '.join(command)}\n"
            f"exit={result.returncode}\n"
            f"--- stdout ---\n{result.stdout}\n"
            f"--- stderr ---\n{result.stderr}\n",
            encoding="utf-8",
        )
        if not result.ok:
            tail = (result.stderr or result.stdout).strip().splitlines()
            suffix = f": {tail[-1]}" if tail else ""
            raise PrepareError(
                f"build task {task['id']} failed with exit {result.returncode}{suffix}"
            )
        if not source.is_file():
            raise PrepareError(
                f"build task {task['id']} did not produce expected output {task['source']}"
            )
        destination = release_dir / str(task["path"])
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination)
        digest = sha256_file(destination)

        mapping_source = (
            repo_root
            / "build/app/outputs/mapping"
            / f"{task['flavor']}Release"
            / "mapping.txt"
        )
        if mapping_source.is_file():
            shutil.copy2(mapping_source, work_dir / "mapping" / f"{task['id']}.txt")
        symbols_source = (
            repo_root
            / "build/app/outputs/native-debug-symbols"
            / f"{task['flavor']}Release"
            / "native-debug-symbols.zip"
        )
        if symbols_source.is_file():
            shutil.copy2(
                symbols_source,
                work_dir / "native-debug-symbols" / f"{task['id']}.zip",
            )

        signing_key = str(task["signing_key"])
        artifacts.append(
            {
                "id": task["id"],
                "path": task["path"],
                "kind": task["kind"],
                "flavor": task["flavor"],
                "distribution": task["distribution"],
                "purpose": task["purpose"],
                "signing_key": signing_key,
                "expected_package": task["expected_package"],
                "expected_label": task["expected_label"],
                "expected_abis": task["abis"],
                "expect_discord": task["discord_enabled"],
                "expected_signer_sha256": signers.get(signing_key),
                "sha256": digest,
                "size_bytes": destination.stat().st_size,
                "command": task["command"],
                "target_platforms": task["target_platforms"],
            }
        )
    return artifacts


def write_checksum_file(path: Path, entries: Sequence[tuple[str, str]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    lines = [f"{digest}  {name}\n" for name, digest in sorted(entries)]
    path.write_text("".join(lines), encoding="utf-8")


def write_release_checksums(
    release_dir: Path, artifacts: Sequence[Mapping[str, Any]]
) -> dict[str, Any]:
    github_artifacts = [
        artifact for artifact in artifacts if artifact["distribution"] == "github"
    ]
    distribution_artifacts = [
        artifact
        for artifact in artifacts
        if artifact["distribution"] in ("github", "play")
    ]
    public_path = release_dir / "github" / "SHA256SUMS"
    if github_artifacts:
        write_checksum_file(
            public_path,
            [
                (Path(str(artifact["path"])).name, str(artifact["sha256"]))
                for artifact in github_artifacts
            ],
        )
    elif public_path.exists():
        public_path.unlink()
    private_path = release_dir / "reports" / "checksums.sha256"
    write_checksum_file(
        private_path,
        [
            (Path(str(artifact["path"])).as_posix(), str(artifact["sha256"]))
            for artifact in distribution_artifacts
        ],
    )
    return {
        "public": str(public_path) if github_artifacts else None,
        "private": str(private_path),
    }


def build_github_release_notes(repo_root: Path, version: str) -> tuple[str, bool]:
    release_doc = repo_root / "docs" / f"RELEASE_{version}.md"
    header = (
        f"![Flick {version}](https://raw.githubusercontent.com/"
        "moss-apps/Flick/main/docs/release_post.png)\n\n"
    )
    if not release_doc.is_file():
        return (
            header
            + f"## Flick {version}\n\n"
            + "[TODO: release notes are missing. Write them before publishing.]\n",
            False,
        )
    text = release_doc.read_text(encoding="utf-8").lstrip()
    if re.match(r"^#\s+", text):
        text = re.sub(
            r"^#\s+.*$",
            f"## Flick {version}",
            text,
            count=1,
            flags=re.MULTILINE,
        )
    else:
        text = f"## Flick {version}\n\n{text}"
    return header + text, True


def _release_summary_text(repo_root: Path, version: str) -> str:
    release_doc = repo_root / "docs" / f"RELEASE_{version}.md"
    if not release_doc.is_file():
        return "Release notes need review before publishing."
    lines = release_doc.read_text(encoding="utf-8").splitlines()
    paragraph: list[str] = []
    found_heading = False
    for line in lines:
        stripped = line.strip()
        if not found_heading:
            if stripped.startswith("# "):
                found_heading = True
            continue
        if not stripped:
            if paragraph:
                break
            continue
        if stripped.startswith("#"):
            if paragraph:
                break
            continue
        paragraph.append(stripped)
    return " ".join(paragraph).strip() or "Release notes need review before publishing."


def build_play_release_notes(repo_root: Path, info: ReleaseInfo) -> str:
    summary = " ".join(_release_summary_text(repo_root, info.version).split())
    if len(summary) > 500:
        summary = summary[:497].rstrip() + "..."
    return (
        f"Flick {info.version} (versionCode {info.version_code}) — "
        "Google Play release notes draft\n\n"
        f"{summary}\n\n"
        "Review before pasting into Google Play Console. Upload only the play AAB. "
        "Play builds update only through Google Play; do not mention GitHub APK or "
        "Flick Nightly downloads in Play release notes. Do not resubmit All Files Access.\n"
    )


def _archive_display_path(archive_dir: Path) -> str:
    try:
        relative = archive_dir.resolve().relative_to(Path.home().resolve())
        return "~/" + relative.as_posix()
    except ValueError:
        return str(archive_dir)


def archive_release_artifacts(
    repo_root: Path,
    release_dir: Path,
    work_dir: Path,
    archive_dir: Path,
    manifest: Mapping[str, Any],
    artifacts: Sequence[Mapping[str, Any]],
    tasks: Sequence[Mapping[str, Any]],
) -> dict[str, Any]:
    """Archive private mappings, native symbols, Rust libs, and manifests."""
    if archive_dir.exists():
        shutil.rmtree(archive_dir)
    (archive_dir / "mapping").mkdir(parents=True, exist_ok=True)
    (archive_dir / "symbols" / "native-debug-symbols").mkdir(parents=True, exist_ok=True)
    (archive_dir / "builds").mkdir(parents=True, exist_ok=True)

    checks: list[dict[str, Any]] = []
    archived_files: list[str] = []

    def copy_checked(name: str, source: Path, destination: Path) -> None:
        if not source.is_file():
            checks.append({"name": name, "status": "FAIL", "detail": f"missing {source}"})
            return
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination)
        archived_files.append(destination.relative_to(archive_dir).as_posix())
        checks.append(
            {
                "name": name,
                "status": "PASS",
                "detail": destination.relative_to(archive_dir).as_posix(),
            }
        )

    build_flavors: list[str] = []
    for task in tasks:
        if task["flavor"] not in build_flavors:
            build_flavors.append(str(task["flavor"]))
    official_task_by_flavor: dict[str, str] = {}
    for task in tasks:
        if task["distribution"] in ("github", "play"):
            official_task_by_flavor[str(task["flavor"])] = str(task["id"])
    fallback_task_by_flavor: dict[str, str] = {}
    for task in tasks:
        fallback_task_by_flavor[str(task["flavor"])] = str(task["id"])

    for flavor in build_flavors:
        build_id = official_task_by_flavor.get(flavor) or fallback_task_by_flavor[flavor]
        copy_checked(
            f"R8 mapping ({flavor})",
            work_dir / "mapping" / f"{build_id}.txt",
            archive_dir / "mapping" / f"{flavor}Release-mapping.txt",
        )
        copy_checked(
            f"Native debug symbols ({flavor})",
            work_dir / "native-debug-symbols" / f"{build_id}.zip",
            archive_dir / "symbols" / "native-debug-symbols" / f"{flavor}Release.zip",
        )

    abis = sorted(
        {
            abi
            for artifact in artifacts
            for abi in artifact.get("expected_abis", [])
        }
    )
    for abi in abis:
        triple = RUST_TARGETS.get(abi)
        if triple is None:
            checks.append(
                {
                    "name": f"Rust symbols ({abi})",
                    "status": "FAIL",
                    "detail": f"no Rust target triple mapping for ABI {abi}",
                }
            )
            continue
        copy_checked(
            f"Rust symbols ({abi})",
            repo_root
            / "build/rust_lib_flick_player/build"
            / triple
            / "release/librust_lib_flick_player.so",
            archive_dir / "symbols" / abi / "librust_lib_flick_player.so",
        )

    build_copy_failures = 0
    for artifact in artifacts:
        source = release_dir / str(artifact["path"])
        destination = archive_dir / "builds" / str(artifact["path"])
        if not source.is_file():
            build_copy_failures += 1
            continue
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, destination)
        archived_files.append(destination.relative_to(archive_dir).as_posix())
    checks.append(
        {
            "name": "Archived built artifacts",
            "status": "PASS" if build_copy_failures == 0 else "FAIL",
            "detail": (
                f"{len(artifacts)} artifacts copied"
                if build_copy_failures == 0
                else f"{build_copy_failures} source artifacts missing"
            ),
        }
    )

    manifest_copy = archive_dir / "build-manifest.json"
    manifest_copy.write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    archived_files.append("build-manifest.json")
    return {
        "path": _archive_display_path(archive_dir),
        "path_absolute": str(archive_dir),
        "files": sorted(archived_files),
        "checks": checks,
        "status": "PASS" if all(check["status"] == "PASS" for check in checks) else "FAIL",
    }


def _write_json(path: Path, payload: Mapping[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )


def _status_row(area: str, name: str, status: str, detail: str) -> dict[str, Any]:
    return {"area": area, "name": name, "status": status, "detail": detail}


def build_readiness_markdown(
    info: ReleaseInfo,
    git_state: Mapping[str, Any],
    preflight_checks: Sequence[Mapping[str, Any]],
    host_checks: Sequence[Mapping[str, Any]],
    verification: Mapping[str, Any] | None,
    archive: Mapping[str, Any] | None,
    channels: Sequence[str],
    full_matrix: bool,
    generated_at: str,
    release_dir: Path,
    failure_detail: str | None = None,
) -> tuple[str, bool]:
    """Render the release readiness report and return (markdown, all_automated_pass)."""
    rows: list[dict[str, Any]] = []
    for check in preflight_checks:
        rows.append(
            _status_row(
                "Preflight",
                str(check["name"]),
                str(check["status"]),
                str(check.get("detail", "")),
            )
        )
    for check in host_checks:
        rows.append(
            _status_row(
                "Host checks",
                str(check["name"]),
                str(check["status"]),
                str(check.get("detail", "")),
            )
        )
    if failure_detail:
        rows.append(_status_row("Build", "Automated preparation", "FAIL", failure_detail))
    if verification is not None:
        for check in verification.get("global_checks", []):
            rows.append(
                _status_row(
                    "Artifact verification",
                    str(check["name"]),
                    str(check["status"]),
                    str(check.get("detail", "")),
                )
            )
        for artifact in verification.get("artifacts", []):
            failed = [
                f"{check['name']}: {check['detail']}"
                for check in artifact.get("checks", [])
                if check["status"] != "PASS"
            ]
            row = _status_row(
                "Artifact verification",
                f"{artifact.get('id') or artifact.get('path')} ({artifact.get('path')})",
                str(artifact["status"]),
                "; ".join(failed) if failed else "all checks passed",
            )
            rows.append(row)
    if archive is not None:
        for check in archive.get("checks", []):
            rows.append(
                _status_row(
                    "Private archive",
                    str(check["name"]),
                    str(check["status"]),
                    str(check.get("detail", "")),
                )
            )

    all_pass = all(row["status"] != "FAIL" for row in rows)

    scope = " + ".join("GitHub APKs" if channel == "github" else "Google Play AAB" for channel in channels)
    lines = [
        "# Flick Release Readiness",
        "",
        f"- **Version:** {info.version}",
        f"- **Version code:** {info.version_code}",
        f"- **Source commit:** {git_state.get('commit') or 'unknown'} ({git_state.get('short_commit') or 'unknown'})",
        f"- **Branch:** {git_state.get('branch') or 'unknown'}",
        f"- **Working tree dirty:** {'yes' if git_state.get('dirty') else 'no'}",
        f"- **Generated:** {generated_at}",
        f"- **Scope:** {scope}",
        f"- **Validation matrix:** {'full' if full_matrix else 'distribution builds only'}",
        f"- **Staging directory:** `{release_dir}`",
        "",
        "## Automated checks",
        "",
        "| Area | Check | Result | Detail |",
        "|---|---|:---:|---|",
    ]
    for row in rows:
        detail = str(row["detail"]).replace("|", "\\|").replace("\n", " ")
        name = str(row["name"]).replace("|", "\\|")
        lines.append(
            f"| {row['area']} | {name} | {row['status']} | {detail} |"
        )

    lines.extend(["", "## Manual gates", ""])
    manual: list[str] = []
    tag_check = next(
        (check for check in preflight_checks if check["name"] == "Release tag matches source"),
        None,
    )
    if tag_check and tag_check["status"] != "PASS":
        manual.append(
            f"Resolve the `{info.version}` tag against commit "
            f"`{git_state.get('commit') or 'unknown'}` after final validation."
        )
    if not full_matrix:
        manual.append(
            "Full validation matrix was not run; run `python3 tool/prepare_release.py "
            "--full-matrix` before publishing."
        )
    if set(channels) != {"github", "play"}:
        manual.append(
            "Partial build scope selected; prepare the missing distribution channel before publishing."
        )
    manual.extend(
        [
            f"Review `docs/RELEASE_{info.version}.md`, `CHANGELOG.md`, and the in-app What's New entry; review the generated notes under `notes/`.",
            "Complete device smoke tests from `docs/RELEASING.md` (clean install/update with data retained, launch/scan/playback/Japanese romanization, notification/widgets/cast/TV/Android Auto, Discord enabled+disabled, and USB DAC/DSD hardware where affected).",
            "Confirm the private R8/native symbol archive is backed up and accessible only to the release owner.",
            "Publish GitHub Releases manually: upload both files in `github/` plus `github/SHA256SUMS` to the pre-release tag; never upload the Play AAB there and never modify the rolling `canary` Flick Nightly release.",
            f"Publish Google Play manually: upload only `play/flick_{info.version}-official-play.aab` with versionCode {info.version_code}; Do not resubmit All Files Access.",
        ]
    )
    for item in manual:
        lines.append(f"- [TODO] {item}")

    lines.extend(
        [
            "",
            "## Status",
            "",
            f"**Automated checks:** {'PASS' if all_pass else 'FAIL'}",
            "",
            "**Publish status:** NOT READY TO PUBLISH",
            "",
            "Manual gates and store-side checks remain required even when automated checks pass.",
            "",
        ]
    )
    return "\n".join(lines), all_pass


def _console_lines(checks: Sequence[Mapping[str, Any]]) -> list[str]:
    lines: list[str] = []
    for check in checks:
        lines.append(
            f"[{check['status']}] {check['name']}: {check.get('detail', '')}".rstrip(": ")
        )
    return lines


def prepare_release(
    repo_root: Path = DEFAULT_REPO_ROOT,
    artifacts_dir: Path = DEFAULT_ARTIFACTS_DIR,
    channels: Sequence[str] = ("github", "play"),
    full_matrix: bool = False,
    preflight_only: bool = False,
    allow_dirty: bool = False,
    runner: CommandRunner | None = None,
    toolchain: Toolchain | None = None,
    env: Mapping[str, str] | None = None,
    host_commands: Sequence[Mapping[str, Any]] | None = None,
    which: Any = shutil.which,
    now: str | None = None,
    free_bytes: int | None = None,
) -> dict[str, Any]:
    """Prepare a release and return structured results for CLI/tests."""
    repo_root = Path(repo_root)
    artifacts_dir = Path(artifacts_dir).expanduser()
    environment = os.environ if env is None else env
    runner = runner or CommandRunner()
    info = read_release_info(repo_root)
    toolchain = toolchain or discover_toolchain(repo_root, environment)
    generated_at = now or datetime.now(timezone.utc).replace(microsecond=0).isoformat()

    preflight_checks, context = run_preflight(
        repo_root,
        info,
        runner,
        toolchain,
        env=environment,
        which=which,
        allow_dirty=allow_dirty,
        full_matrix=full_matrix,
        free_bytes=free_bytes,
    )
    result: dict[str, Any] = {
        "info": info,
        "preflight": preflight_checks,
        "context": context,
        "release_dir": repo_root / "build" / "releases" / info.version,
        "preflight_only": preflight_only,
        "verification": None,
        "archive": None,
        "host_checks": [],
        "summary_path": None,
        "notes": {},
        "exit_code": 0,
    }
    if preflight_only:
        result["exit_code"] = (
            1 if any(check["status"] == "FAIL" for check in preflight_checks) else 0
        )
        return result

    blockers = [
        check
        for check in preflight_checks
        if check["status"] == "FAIL" and check.get("blocks_build")
    ]
    if blockers:
        result["exit_code"] = 1
        result["failure_detail"] = (
            "blocking preflight failures: "
            + "; ".join(str(check["name"]) for check in blockers)
        )
        return result

    release_dir: Path = result["release_dir"]
    if release_dir.exists():
        shutil.rmtree(release_dir)
    release_dir.mkdir(parents=True, exist_ok=True)
    reports_dir = release_dir / "reports"
    notes_dir = release_dir / "notes"
    log_dir = reports_dir / "logs"
    work_dir = release_dir / ".work"
    reports_dir.mkdir(parents=True, exist_ok=True)
    notes_dir.mkdir(parents=True, exist_ok=True)

    git_state = context.get("git", {})
    checksums: dict[str, Any] = {}

    def finish_failure(detail: str) -> dict[str, Any]:
        markdown, _ = build_readiness_markdown(
            info,
            git_state,
            preflight_checks,
            result["host_checks"],
            result["verification"],
            result["archive"],
            channels,
            full_matrix,
            generated_at,
            release_dir,
            failure_detail=detail,
        )
        summary_path = reports_dir / "release-summary.md"
        summary_path.write_text(markdown, encoding="utf-8")
        result["summary_path"] = summary_path
        result["failure_detail"] = detail
        result["exit_code"] = 1
        return result

    try:
        host_checks = run_host_checks(
            repo_root, runner, log_dir, commands=host_commands
        )
        result["host_checks"] = host_checks
        if any(check["status"] != "PASS" for check in host_checks):
            failed = [check["name"] for check in host_checks if check["status"] != "PASS"]
            return finish_failure("host checks failed: " + ", ".join(failed))

        tasks = plan_build_tasks(info, channels, full_matrix)
        try:
            artifacts = execute_builds(
                repo_root,
                release_dir,
                work_dir,
                tasks,
                context.get("signers", {}),
                runner,
                log_dir,
            )
        except PrepareError as exc:
            return finish_failure(str(exc))

        archive_dir = artifacts_dir / info.version / str(git_state.get("short_commit") or "unknown")
        manifest: dict[str, Any] = {
            "schema_version": SCHEMA_VERSION,
            "generated_at": generated_at,
            "repo_root": str(repo_root.resolve()),
            "release": {
                "version": info.version,
                "version_code": info.version_code,
                "prerelease": info.prerelease,
                "channel": info.channel,
                "tag": info.version,
            },
            "source": {
                "commit": git_state.get("commit"),
                "short_commit": git_state.get("short_commit"),
                "branch": git_state.get("branch"),
                "dirty": bool(git_state.get("dirty")),
                "allow_dirty": allow_dirty,
            },
            "scope": {
                "channels": list(channels),
                "full_matrix": full_matrix,
                "complete_distribution": set(channels) == {"github", "play"},
            },
            "signing": {
                key: value for key, value in context.get("signers", {}).items()
            },
            "archive": {
                "path": _archive_display_path(archive_dir),
                "path_absolute": str(archive_dir),
            },
            "preflight": preflight_checks,
            "host_checks": [
                {key: value for key, value in check.items() if key != "command"}
                for check in host_checks
            ],
            "artifacts": artifacts,
        }
        _write_json(reports_dir / "build-manifest.json", manifest)

        checksums = write_release_checksums(release_dir, artifacts)
        try:
            verification = verify_release_directory(
                release_dir,
                runner=runner,
                toolchain=toolchain,
                env=environment,
                generated_at=generated_at,
            )
        except VerificationError as exc:
            return finish_failure(f"artifact verification failed to run: {exc}")
        result["verification"] = verification
        _write_json(reports_dir / "verification.json", verification)

        verified_by_id = {
            str(artifact.get("id")): artifact
            for artifact in verification.get("artifacts", [])
        }
        for artifact in manifest["artifacts"]:
            verified = verified_by_id.get(str(artifact.get("id")))
            if verified is not None:
                artifact["metadata"] = verified.get("metadata", {})
                artifact["verification_status"] = verified.get("status")

        github_notes, github_notes_current = build_github_release_notes(
            repo_root, info.version
        )
        play_notes = build_play_release_notes(repo_root, info)
        (notes_dir / "github-release.md").write_text(github_notes, encoding="utf-8")
        (notes_dir / "play-release.txt").write_text(play_notes, encoding="utf-8")
        result["notes"] = {
            "github": str(notes_dir / "github-release.md"),
            "play": str(notes_dir / "play-release.txt"),
            "github_current": github_notes_current,
        }

        archive = archive_release_artifacts(
            repo_root,
            release_dir,
            work_dir,
            archive_dir,
            manifest,
            artifacts,
            tasks,
        )
        result["archive"] = archive
        manifest["archive"]["checks"] = archive["checks"]
        manifest["archive"]["status"] = archive["status"]
        manifest["checksums"] = checksums
        manifest["verification"] = {
            "status": verification["status"],
            "summary": verification["summary"],
        }
        _write_json(reports_dir / "build-manifest.json", manifest)
        shutil.copy2(
            reports_dir / "build-manifest.json",
            archive_dir / "build-manifest.json",
        )

        markdown, automated_pass = build_readiness_markdown(
            info,
            git_state,
            preflight_checks,
            host_checks,
            verification,
            archive,
            channels,
            full_matrix,
            generated_at,
            release_dir,
        )
        summary_path = reports_dir / "release-summary.md"
        summary_path.write_text(markdown, encoding="utf-8")
        result["summary_path"] = summary_path
        result["automated_pass"] = automated_pass
        result["exit_code"] = 0 if automated_pass else 1
        return result
    finally:
        if work_dir.exists():
            shutil.rmtree(work_dir, ignore_errors=True)


def print_preflight(checks: Sequence[Mapping[str, Any]]) -> None:
    print("Flick release preflight")
    for line in _console_lines(checks):
        print(line)
    failed = [check for check in checks if check["status"] == "FAIL"]
    print(f"Status: {'FAIL' if failed else 'PASS'}")


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Prepare and verify a local Flick release without uploading."
    )
    parser.add_argument(
        "--repo",
        type=Path,
        default=DEFAULT_REPO_ROOT,
        help="Repository root (default: current Flick checkout)",
    )
    parser.add_argument(
        "--artifacts-dir",
        type=Path,
        default=DEFAULT_ARTIFACTS_DIR,
        help="Base directory for private symbol/R8 archives",
    )
    scope = parser.add_mutually_exclusive_group()
    scope.add_argument(
        "--preflight",
        action="store_true",
        help="Run preflight checks only, without building",
    )
    scope.add_argument(
        "--github-only",
        action="store_true",
        help="Build only GitHub APK artifacts",
    )
    scope.add_argument(
        "--play-only",
        action="store_true",
        help="Build only the Google Play AAB",
    )
    parser.add_argument(
        "--full-matrix",
        action="store_true",
        help="Also build Play APKs, canary APK, and Discord-disabled validation APKs",
    )
    parser.add_argument(
        "--allow-dirty",
        action="store_true",
        help="Allow a dirty tree for local-only staging (never publishable)",
    )
    args = parser.parse_args(argv)

    channels = ["github", "play"]
    if args.github_only:
        channels = ["github"]
    elif args.play_only:
        channels = ["play"]

    try:
        result = prepare_release(
            repo_root=args.repo,
            artifacts_dir=args.artifacts_dir,
            channels=channels,
            full_matrix=args.full_matrix,
            preflight_only=args.preflight,
            allow_dirty=args.allow_dirty,
        )
    except PrepareError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2

    if args.preflight:
        print_preflight(result["preflight"])
        return int(result["exit_code"])

    info: ReleaseInfo = result["info"]
    print(f"Flick {info.version} release preparation")
    for check in result["preflight"]:
        if check["status"] != "PASS":
            print(f"[{check['status']}] {check['name']}: {check['detail']}")
    if result.get("failure_detail"):
        print(f"[FAIL] {result['failure_detail']}")
    if result["verification"] is not None:
        verification = result["verification"]
        for artifact in verification["artifacts"]:
            print(f"[{artifact['status']}] {artifact['path']}")
        for check in verification["global_checks"]:
            print(f"[{check['status']}] {check['name']}: {check['detail']}")
    if result["archive"] is not None:
        print(f"[{result['archive']['status']}] Private symbol archive: {result['archive']['path']}")
    print(f"Staging directory: {result['release_dir']}")
    if result["summary_path"] is not None:
        print(f"Readiness report: {result['summary_path']}")
    automated_pass = result.get("automated_pass")
    if automated_pass is not None:
        print(f"Automated checks: {'PASS' if automated_pass else 'FAIL'}")
    print("Publish status: NOT READY TO PUBLISH")
    return int(result["exit_code"])


if __name__ == "__main__":
    raise SystemExit(main())

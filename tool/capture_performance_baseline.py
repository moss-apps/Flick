#!/usr/bin/env python3
"""Capture Flick performance-baseline provenance and artifact snapshots.

Never reads or records signing credentials, keystore contents, or Discord
application-ID values. Outputs stay outside the repository by default
(~/.local/share/flick/performance/...).

Usage:
    # Preserve existing build/app/outputs artifacts before rebuilding
    python3 tool/capture_performance_baseline.py

    # Archive one controlled release artifact after a build
    python3 tool/capture_performance_baseline.py \
      --stage baseline \
      --artifact build/app/outputs/apk/full/release/app-full-release.apk \
      --name full-arm64-release.apk
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import apk_size_report  # noqa: E402

SCHEMA_VERSION = 1
ARTIFACT_SUFFIXES = apk_size_report.ARTIFACT_SUFFIXES


def _run(cmd: list[str], cwd: Path = REPO_ROOT, timeout: int = 45) -> str | None:
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(cwd),
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=timeout,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    # Keep leading spaces: porcelain status lines start with a space for
    # unstaged changes, and path extraction relies on the fixed column.
    output = proc.stdout.rstrip()
    if proc.returncode != 0 and not output:
        return None
    return output


def _first_line(text: str | None) -> str | None:
    if not text:
        return None
    for line in text.splitlines():
        if line.strip():
            return line.strip()
    return None


def _git_info() -> dict[str, Any]:
    head = _run(["git", "rev-parse", "HEAD"])
    branch = _run(["git", "rev-parse", "--abbrev-ref", "HEAD"])
    status = _run(["git", "status", "--porcelain=v1", "-uall"])
    changed_paths = []
    if status:
        for line in status.splitlines():
            if len(line) >= 4:
                changed_paths.append(line[3:])
    return {
        "head": head or None,
        "branch": branch or None,
        "dirty": bool(changed_paths),
        "changed_paths": changed_paths,
    }


def _flutter_info() -> dict[str, Any]:
    raw = _run(["flutter", "--version", "--machine"], timeout=60)
    if not raw:
        return {}
    try:
        parsed = json.loads(raw)
    except json.JSONDecodeError:
        return {"raw_version": _first_line(raw)}
    keys = (
        "frameworkVersion",
        "channel",
        "frameworkRevision",
        "engineRevision",
        "dartSdkVersion",
        "devToolsVersion",
    )
    return {key: parsed.get(key) for key in keys if parsed.get(key) is not None}


def _gradle_info() -> dict[str, Any]:
    info: dict[str, Any] = {}
    wrapper = REPO_ROOT / "android/gradle/wrapper/gradle-wrapper.properties"
    if wrapper.exists():
        match = re.search(
            r"^distributionUrl=.*gradle-([0-9][^/]*?)-(?:all|bin)\.zip$",
            wrapper.read_text(encoding="utf-8"),
            flags=re.MULTILINE,
        )
        if match:
            info["gradle_wrapper_version"] = match.group(1)
    settings = REPO_ROOT / "android/settings.gradle.kts"
    if settings.exists():
        text = settings.read_text(encoding="utf-8")
        agp = re.search(
            r'id\("com\.android\.application"\)\s+version\s+"([^"]+)"', text
        )
        kotlin = re.search(
            r'id\("org\.jetbrains\.kotlin\.android"\)\s+version\s+"([^"]+)"',
            text,
        )
        if agp:
            info["android_gradle_plugin"] = agp.group(1)
        if kotlin:
            info["kotlin_gradle_plugin"] = kotlin.group(1)
    return info


def _android_info() -> dict[str, Any]:
    android_home = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    ndk_installed: list[str] = []
    if android_home:
        ndk_dir = Path(android_home) / "ndk"
        if ndk_dir.is_dir():
            ndk_installed = sorted(
                p.name for p in ndk_dir.iterdir() if p.is_dir()
            )
    return {
        "android_home_set": bool(android_home),
        "android_ndk_home_set": bool(os.environ.get("ANDROID_NDK_HOME")),
        "ndk_installed": ndk_installed,
    }


def _discord_info() -> dict[str, Any]:
    aar = REPO_ROOT / "android/app/libs/discord_partner_sdk.aar"
    info: dict[str, Any] = {"sdk_aar_present": aar.is_file()}
    if aar.is_file():
        info["sdk_aar_sha256"] = apk_size_report.sha256_file(aar)
        info["sdk_aar_bytes"] = aar.stat().st_size

    configured = False
    local_props = REPO_ROOT / "android/local.properties"
    if local_props.is_file():
        try:
            for line in local_props.read_text(encoding="utf-8").splitlines():
                stripped = line.strip()
                if not stripped or stripped.startswith("#") or "=" not in stripped:
                    continue
                key, value = stripped.split("=", 1)
                if key.strip() == "discord.application.id":
                    try:
                        configured = int(value.strip()) > 0
                    except ValueError:
                        configured = False
        except OSError:
            configured = False
    # Only record whether a valid positive ID is configured; never the value.
    info["application_id_configured_in_local_properties"] = configured
    return info


def _lockfiles_info() -> dict[str, Any]:
    paths = (
        "pubspec.lock",
        "rust/Cargo.lock",
        "android/gradle/wrapper/gradle-wrapper.properties",
        "android/settings.gradle.kts",
        "android/app/build.gradle.kts",
        "rust/Cargo.toml",
    )
    result: dict[str, Any] = {}
    for rel in paths:
        path = REPO_ROOT / rel
        if path.is_file():
            result[rel] = {
                "sha256": apk_size_report.sha256_file(path),
                "bytes": path.stat().st_size,
            }
    return result


def capture_provenance() -> dict[str, Any]:
    flutter = _flutter_info()
    return {
        "schema_version": SCHEMA_VERSION,
        "captured_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "host": {
            "platform": platform.platform(),
            "python": sys.version.split()[0],
        },
        "git": _git_info(),
        "tools": {
            "flutter": flutter,
            "dart": _first_line(_run(["dart", "--version"])),
            "rustc": _first_line(_run(["rustc", "--version"])),
            "cargo": _first_line(_run(["cargo", "--version"])),
            "rustup_targets": _run(["rustup", "target", "list", "--installed"]),
            "java": _first_line(_run(["java", "-version"])),
            **(_gradle_info()),
        },
        "android": _android_info(),
        "discord": _discord_info(),
        "lockfiles": _lockfiles_info(),
    }


def _sha256(path: Path) -> str:
    return apk_size_report.sha256_file(path)


def _copy_checked(src: Path, dest: Path, force: bool) -> None:
    if not src.exists():
        raise apk_size_report.ReportError(f"artifact not found: {src}")
    if not src.is_file():
        raise apk_size_report.ReportError(f"artifact is not a file: {src}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists():
        if _sha256(dest) == _sha256(src):
            return
        if not force:
            raise apk_size_report.ReportError(
                f"refusing to overwrite existing artifact with different bytes: {dest} "
                "(pass --force to replace)"
            )
    shutil.copy2(src, dest)


def _read_json(path: Path) -> dict[str, Any] | None:
    if not path.is_file():
        return None
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return None


def _write_json(path: Path, data: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def _update_manifest(
    stage_dir: Path,
    stage: str,
    label: str,
    new_records: list[dict[str, Any]],
) -> dict[str, Any]:
    manifest_path = stage_dir / "manifest.json"
    manifest = _read_json(manifest_path) or {
        "schema_version": SCHEMA_VERSION,
        "stage": stage,
        "artifacts": [],
    }
    records = manifest.get("artifacts", [])
    by_stored = {record.get("stored_path"): record for record in records}
    for record in new_records:
        by_stored[record["stored_path"]] = record
    manifest = {
        "schema_version": SCHEMA_VERSION,
        "stage": stage,
        "label": label,
        "updated_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "artifacts": sorted(by_stored.values(), key=lambda item: item["stored_path"]),
    }
    _write_json(manifest_path, manifest)
    return manifest


def _write_summary(out_dir: Path, provenance: dict[str, Any]) -> None:
    git = provenance.get("git", {})
    tools = provenance.get("tools", {})
    flutter = tools.get("flutter", {}) if isinstance(tools.get("flutter"), dict) else {}
    lines = [
        "# Flick performance baseline — host summary",
        "",
        f"- Provenance captured: {provenance.get('captured_at_utc', 'unknown')}",
        f"- Git: `{git.get('branch') or '?'}` @ `{git.get('head') or '?'}` "
        f"({'dirty' if git.get('dirty') else 'clean'})",
    ]
    changed_paths = git.get("changed_paths") or []
    if changed_paths:
        lines.append(
            "- Uncommitted paths: "
            + ", ".join(f"`{path}`" for path in changed_paths)
        )
    lines.extend(
        [
            f"- Flutter: {flutter.get('frameworkVersion') or 'unknown'} "
            f"(Dart {flutter.get('dartSdkVersion') or 'unknown'})",
            f"- Rust: {tools.get('rustc') or 'unknown'} / "
            f"{tools.get('cargo') or 'unknown'}",
            f"- Java: {tools.get('java') or 'unknown'}",
            f"- Gradle wrapper: {tools.get('gradle_wrapper_version') or 'unknown'}; "
            f"AGP: {tools.get('android_gradle_plugin') or 'unknown'}",
            f"- Discord SDK AAR present: "
            f"{provenance.get('discord', {}).get('sdk_aar_present', 'unknown')}; "
            f"application ID configured: "
            f"{provenance.get('discord', {}).get('application_id_configured_in_local_properties', 'unknown')}",
            "",
            "The archive file size is the download footprint. Unpacked payload is "
            "an estimate of unpacked entries; actual installed storage requires "
            "device measurement. Signing material and application IDs are never "
            "included in provenance.",
        ]
    )

    for stage, title, note in (
        (
            "snapshot",
            "Historical snapshot (build provenance unverified)",
            "Preserved before rebuilding; source revision could not be confirmed.",
        ),
        (
            "baseline",
            "Controlled baseline matrix",
            "Built from the recorded revision using the commands in "
            "`docs/PERFORMANCE_BASELINE.md`.",
        ),
    ):
        stage_dir = out_dir / stage
        manifest = _read_json(stage_dir / "manifest.json")
        lines.extend(["", f"## {title}", "", note, ""])
        if not manifest or not manifest.get("artifacts"):
            lines.append("_No artifacts captured in this stage._")
            continue
        lines.extend(
            [
                "| Artifact | Kind | Flavor | ABIs | Archive size | Unpacked payload | SHA-256 |",
                "|---|---|---|---|---:|---:|---|",
            ]
        )
        for record in manifest["artifacts"]:
            lines.append(
                f"| `{record['stored_path']}` | {record['kind']} "
                f"| {record.get('flavor') or 'unknown'} "
                f"| {', '.join(record.get('abis') or []) or 'none'} "
                f"| {record['archive_size_bytes'] / 1e6:.2f} MB "
                f"| {record['uncompressed_entries_bytes'] / 1e6:.2f} MB "
                f"| `{record['sha256'][:16]}…` |"
            )

    lines.extend(
        [
            "",
            "## Device baseline (user-run)",
            "",
            "Device measurements are not captured by this script. Follow the "
            "scenarios and controls in `docs/PERFORMANCE_BASELINE.md` on the "
            "controlled arm64 reference APK before installing any optimized "
            "build, then store raw device dumps alongside this folder.",
            "",
        ]
    )
    (out_dir / "summary.md").write_text("\n".join(lines), encoding="utf-8")


def _archive_artifacts(
    out_dir: Path,
    stage: str,
    label: str,
    artifacts: list[tuple[Path, Path]],
    top_n: int,
    force: bool,
) -> list[dict[str, Any]]:
    stage_dir = out_dir / stage
    records: list[dict[str, Any]] = []
    for src, relative_dest in artifacts:
        dest = stage_dir / "artifacts" / relative_dest
        _copy_checked(src, dest, force=force)

        report = apk_size_report.analyze_artifact(dest, top_n=top_n)
        report_rel = relative_dest.with_name(relative_dest.name + ".json")
        json_path = stage_dir / "reports" / report_rel
        md_path = json_path.with_suffix(".md")
        _write_json(json_path, report)
        md_path.parent.mkdir(parents=True, exist_ok=True)
        md_path.write_text(
            apk_size_report.render_single_markdown(report), encoding="utf-8"
        )

        artifact = report["artifact"]
        record = {
            "source_path": str(src),
            "stored_path": str(dest.relative_to(out_dir)),
            "report_json": str(json_path.relative_to(out_dir)),
            "report_markdown": str(md_path.relative_to(out_dir)),
            "name": artifact["name"],
            "kind": artifact["kind"],
            "flavor": artifact["flavor"],
            "abis": artifact["abis"],
            "entry_count": artifact["entry_count"],
            "archive_size_bytes": report["totals"]["archive_size_bytes"],
            "compressed_entries_bytes": report["totals"]["compressed_entries_bytes"],
            "uncompressed_entries_bytes": report["totals"][
                "uncompressed_entries_bytes"
            ],
            "sha256": artifact["sha256"],
        }
        records.append(record)
    manifest = _update_manifest(stage_dir, stage, label, records)
    return manifest["artifacts"]


def _snapshot_plan(
    source_root: Path, explicit_artifacts: list[Path], provided_name: str | None
) -> list[tuple[Path, Path]]:
    if explicit_artifacts:
        if provided_name and len(explicit_artifacts) != 1:
            raise apk_size_report.ReportError(
                "--name can only be used with a single --artifact"
            )
        return [
            (src, Path(provided_name) if provided_name else Path(src.name))
            for src in explicit_artifacts
        ]
    if not source_root.exists():
        raise apk_size_report.ReportError(
            f"artifact source root not found: {source_root}"
        )
    found = sorted(
        p for p in source_root.rglob("*")
        if p.is_file() and p.suffix.lower() in ARTIFACT_SUFFIXES
    )
    if not found:
        raise apk_size_report.ReportError(
            f"no .apk/.aab artifacts found under {source_root}"
        )
    return [(path, path.relative_to(source_root)) for path in found]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Capture Flick baseline provenance and archive artifacts."
    )
    parser.add_argument(
        "--out",
        type=Path,
        help="baseline folder (default: ~/.local/share/flick/performance/<date>-<sha>)",
    )
    parser.add_argument(
        "--stage",
        choices=("snapshot", "baseline"),
        default="snapshot",
        help="snapshot existing outputs or archive controlled baseline artifacts",
    )
    parser.add_argument(
        "--artifact",
        action="append",
        default=[],
        type=Path,
        help="artifact to archive (repeatable); snapshot defaults to --source-root discovery",
    )
    parser.add_argument(
        "--name",
        help="stored filename when archiving a single --artifact",
    )
    parser.add_argument(
        "--source-root",
        type=Path,
        default=REPO_ROOT / "build/app/outputs",
        help="root for snapshot discovery or relative source paths",
    )
    parser.add_argument(
        "--label",
        help="manifest label (defaults to historical-unverified for snapshot, "
        "controlled-release-matrix for baseline)",
    )
    parser.add_argument(
        "--top",
        type=int,
        default=20,
        help="largest entries per report (default: 20)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="replace an existing stored artifact with different bytes",
    )
    args = parser.parse_args(argv)

    try:
        if args.top < 0:
            raise apk_size_report.ReportError("--top must be >= 0")
        if args.name and len(args.artifact) != 1:
            raise apk_size_report.ReportError(
                "--name requires exactly one --artifact"
            )
        if args.stage == "baseline" and not args.artifact:
            raise apk_size_report.ReportError(
                "--stage baseline requires at least one --artifact"
            )
        if args.stage == "snapshot" and args.name and len(args.artifact) != 1:
            raise apk_size_report.ReportError(
                "--name requires exactly one --artifact"
            )

        provenance = capture_provenance()
        if args.out:
            out_dir = args.out.expanduser()
        else:
            stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
            short_sha = (provenance["git"].get("head") or "unknown")[:8]
            out_dir = (
                Path.home()
                / ".local/share/flick/performance"
                / f"{stamp}-{short_sha}"
            )
        out_dir = out_dir.resolve()
        out_dir.mkdir(parents=True, exist_ok=True)
        _write_json(out_dir / "provenance.json", provenance)

        source_root = args.source_root.expanduser().resolve()
        if args.stage == "snapshot":
            artifacts = _snapshot_plan(
                source_root, args.artifact, args.name
            )
            # Snapshot paths preserve their layout relative to the source root
            # when discovered, but explicit paths keep just their filename.
            if not args.artifact:
                artifacts = [
                    (src, src.relative_to(source_root))
                    for src, _ in artifacts
                ]
            label = args.label or "historical-unverified"
            stage_out = out_dir / "snapshot"
        else:
            artifacts = []
            for src in args.artifact:
                if not src.is_absolute():
                    src = (REPO_ROOT / src).resolve()
                dest_name = args.name or src.name
                artifacts.append((src, Path(dest_name)))
            label = args.label or "controlled-release-matrix"
            stage_out = out_dir / "baseline"

        records = _archive_artifacts(
            out_dir,
            stage_out.name,
            label,
            artifacts,
            top_n=args.top,
            force=args.force,
        )
        _write_summary(out_dir, provenance)
        print(f"baseline folder: {out_dir}")
        print(f"stage: {stage_out.name} ({len(records)} artifact record(s))")
        for record in records:
            print(
                f"  {record['stored_path']}: "
                f"{record['archive_size_bytes'] / 1e6:.2f} MB, "
                f"ABIs={','.join(record['abis']) or 'none'}, "
                f"sha256={record['sha256'][:12]}"
            )
        return 0
    except apk_size_report.ReportError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())

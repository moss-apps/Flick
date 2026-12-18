#!/usr/bin/env python3
"""Measure Flick APK/AAB footprint and compare release reports.

Uses only the Python standard library. The archive file size is reported
separately from the sum of compressed entries because signing blocks, ZIP
headers, and alignment are not entries; installed size is only an unpacked
payload estimate (real storage use needs on-device measurement).

Usage:
    python3 tool/apk_size_report.py build/app/outputs/flutter-apk/app-full-release.apk
    python3 tool/apk_size_report.py --discover --format json
    python3 tool/apk_size_report.py --compare baseline.json candidate.json
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path
from typing import Any

SCHEMA_VERSION = 1

CATEGORY_ORDER = (
    "Dart AOT",
    "Flutter engine",
    "Rust audio engine",
    "Android DEX",
    "Kuromoji dictionary",
    "Discord SDK",
    "Material icons",
    "Lucide fonts",
    "Other fonts",
    "Android resources",
    "Flutter assets",
    "Other native libraries",
    "Remaining entries",
)

ARTIFACT_SUFFIXES = {".apk", ".aab"}
ABI_RE = re.compile(r"(?:^|/)lib/([^/]+)/[^/]+$")
FLAVOR_RE = re.compile(r"(?:^|[-_.])(full|play)(?:[-_.]|$)")


class ReportError(Exception):
    """User-facing reporting failure."""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _normalized(name: str) -> str:
    return name.replace("\\", "/").lower()


def classify_entry(name: str) -> str:
    """Map a ZIP entry to exactly one footprint category."""
    lower = _normalized(name)
    base = lower.rsplit("/", 1)[-1]

    if base.startswith("classes") and base.endswith(".dex"):
        return "Android DEX"
    if base == "libapp.so":
        return "Dart AOT"
    if base == "libflutter.so":
        return "Flutter engine"
    if base == "librust_lib_flick_player.so":
        return "Rust audio engine"
    if (
        base in ("libdiscord_partner_sdk.so", "libflick_discord.so")
        or base.startswith("libdiscord_")
    ):
        return "Discord SDK"
    if "com/atilika/kuromoji/" in lower or "kuromoji/ipadic/" in lower:
        return "Kuromoji dictionary"
    if base == "materialicons-regular.otf":
        return "Material icons"
    if "lucide_icons_flutter/" in lower or base.startswith("lucide"):
        return "Lucide fonts"
    if base.endswith((".ttf", ".otf", ".ttc")):
        return "Other fonts"
    if (
        lower.startswith("res/")
        or "/res/" in lower
        or base == "resources.arsc"
        or base == "androidmanifest.xml"
    ):
        return "Android resources"
    if lower.startswith("assets/") or "/assets/" in lower:
        return "Flutter assets"
    if base.endswith(".so") and "/lib/" in "/" + lower:
        return "Other native libraries"
    return "Remaining entries"


def _detect_flavor(name: str) -> str | None:
    match = FLAVOR_RE.search(Path(name).name.lower())
    return match.group(1) if match else None


def analyze_artifact(path: str | Path, top_n: int = 20) -> dict[str, Any]:
    """Build a JSON-serializable footprint report for one APK/AAB."""
    artifact_path = Path(path)
    if not artifact_path.exists():
        raise ReportError(f"artifact not found: {artifact_path}")
    if not artifact_path.is_file():
        raise ReportError(f"artifact is not a file: {artifact_path}")

    suffix = artifact_path.suffix.lower()
    if suffix not in ARTIFACT_SUFFIXES:
        raise ReportError(
            f"unsupported artifact type '{artifact_path.suffix}' "
            f"(expected .apk or .aab): {artifact_path}"
        )
    if top_n < 0:
        raise ReportError("--top must be >= 0")

    categories = {
        name: {"name": name, "entries": 0, "compressed_bytes": 0, "uncompressed_bytes": 0}
        for name in CATEGORY_ORDER
    }
    compressed_total = 0
    uncompressed_total = 0
    entry_count = 0
    abis: set[str] = set()
    largest: list[dict[str, Any]] = []

    try:
        with zipfile.ZipFile(artifact_path) as archive:
            for info in archive.infolist():
                if info.is_dir():
                    continue
                entry_count += 1
                compressed_total += info.compress_size
                uncompressed_total += info.file_size

                bucket = categories[classify_entry(info.filename)]
                bucket["entries"] += 1
                bucket["compressed_bytes"] += info.compress_size
                bucket["uncompressed_bytes"] += info.file_size

                abi_match = ABI_RE.search(info.filename)
                if abi_match:
                    abis.add(abi_match.group(1))

                largest.append(
                    {
                        "path": info.filename,
                        "compressed_bytes": info.compress_size,
                        "uncompressed_bytes": info.file_size,
                    }
                )
    except (zipfile.BadZipFile, OSError, EOFError) as exc:
        raise ReportError(f"cannot read archive {artifact_path}: {exc}") from exc

    archive_size = artifact_path.stat().st_size
    archive_overhead = archive_size - compressed_total
    if archive_overhead < 0:
        raise ReportError(
            f"archive overhead is negative for {artifact_path} "
            f"(file {archive_size} B, entries {compressed_total} B)"
        )

    largest.sort(key=lambda item: (-item["uncompressed_bytes"], item["path"]))
    if top_n:
        largest = largest[:top_n]
    else:
        largest = []

    return {
        "schema_version": SCHEMA_VERSION,
        "artifact": {
            "path": str(artifact_path),
            "name": artifact_path.name,
            "kind": suffix[1:],
            "flavor": _detect_flavor(artifact_path.name),
            "abis": sorted(abis),
            "entry_count": entry_count,
            "size_bytes": archive_size,
            "sha256": sha256_file(artifact_path),
        },
        "totals": {
            "archive_size_bytes": archive_size,
            "compressed_entries_bytes": compressed_total,
            "uncompressed_entries_bytes": uncompressed_total,
            "archive_overhead_bytes": archive_overhead,
        },
        "categories": [categories[name] for name in CATEGORY_ORDER],
        "largest_entries": largest,
    }


def discover_artifacts(root: str | Path, top_n: int = 20) -> dict[str, Any]:
    """Analyze all APK/AAB files under a root and flag identical duplicates."""
    root_path = Path(root)
    if not root_path.exists():
        raise ReportError(f"discovery root not found: {root_path}")
    if not root_path.is_dir():
        raise ReportError(f"discovery root is not a directory: {root_path}")

    paths = sorted(
        p for p in root_path.rglob("*")
        if p.is_file() and p.suffix.lower() in ARTIFACT_SUFFIXES
    )
    reports = [analyze_artifact(path, top_n=top_n) for path in paths]

    by_hash: dict[str, list[str]] = {}
    for report in reports:
        artifact = report["artifact"]
        by_hash.setdefault(artifact["sha256"], []).append(artifact["path"])
    duplicates = [
        {"sha256": digest, "paths": sorted(paths_for_hash)}
        for digest, paths_for_hash in sorted(by_hash.items())
        if len(paths_for_hash) > 1
    ]

    return {
        "schema_version": SCHEMA_VERSION,
        "root": str(root_path),
        "artifacts": reports,
        "duplicates": duplicates,
    }


def _validate_report(report: dict[str, Any], label: str) -> None:
    if not isinstance(report, dict):
        raise ReportError(f"{label} report is not a JSON object")
    if report.get("schema_version") != SCHEMA_VERSION:
        raise ReportError(
            f"{label} report has unsupported schema_version "
            f"{report.get('schema_version')!r}"
        )
    if "artifact" not in report or "totals" not in report or "categories" not in report:
        raise ReportError(
            f"{label} report is not a single-artifact report "
            "(discovery collections cannot be compared directly)"
        )
    artifact = report["artifact"]
    if not isinstance(artifact, dict):
        raise ReportError(f"{label} report has malformed artifact metadata")
    for key in ("kind", "abis", "size_bytes", "sha256", "name"):
        if key not in artifact:
            raise ReportError(f"{label} report is missing artifact.{key}")
    totals = report["totals"]
    if not isinstance(totals, dict):
        raise ReportError(f"{label} report has malformed totals")
    for key in (
        "archive_size_bytes",
        "compressed_entries_bytes",
        "uncompressed_entries_bytes",
        "archive_overhead_bytes",
    ):
        if key not in totals:
            raise ReportError(f"{label} report is missing totals.{key}")
    if not isinstance(report["categories"], list):
        raise ReportError(f"{label} report has malformed categories")


def _metric_delta(baseline: int, candidate: int) -> dict[str, Any]:
    delta = candidate - baseline
    percent = (delta / baseline * 100.0) if baseline else None
    return {
        "baseline": baseline,
        "candidate": candidate,
        "delta_bytes": delta,
        "delta_percent": percent,
    }


def compare_reports(
    baseline: dict[str, Any], candidate: dict[str, Any]
) -> dict[str, Any]:
    """Compare two single-artifact reports, rejecting incompatible builds."""
    _validate_report(baseline, "baseline")
    _validate_report(candidate, "candidate")

    base_art = baseline["artifact"]
    cand_art = candidate["artifact"]
    incompatibilities: list[str] = []
    if base_art["kind"] != cand_art["kind"]:
        incompatibilities.append(
            f"kind {base_art['kind']!r} != {cand_art['kind']!r}"
        )
    base_flavor = base_art.get("flavor")
    cand_flavor = cand_art.get("flavor")
    if base_flavor and cand_flavor and base_flavor != cand_flavor:
        incompatibilities.append(
            f"flavor {base_flavor!r} != {cand_flavor!r}"
        )
    if list(base_art["abis"]) != list(cand_art["abis"]):
        incompatibilities.append(
            f"ABIs {base_art['abis']!r} != {cand_art['abis']!r}"
        )
    if incompatibilities:
        raise ReportError(
            "incompatible artifacts: " + "; ".join(incompatibilities)
        )

    base_totals = baseline["totals"]
    cand_totals = candidate["totals"]
    totals = {
        key: _metric_delta(base_totals[key], cand_totals[key])
        for key in (
            "archive_size_bytes",
            "compressed_entries_bytes",
            "uncompressed_entries_bytes",
            "archive_overhead_bytes",
        )
    }

    base_categories = {item.get("name"): item for item in baseline["categories"]}
    cand_categories = {item.get("name"): item for item in candidate["categories"]}
    category_names = list(CATEGORY_ORDER)
    for name in sorted((set(base_categories) | set(cand_categories)) - set(category_names)):
        if name:
            category_names.append(name)

    categories = []
    for name in category_names:
        base_item = base_categories.get(name, {})
        cand_item = cand_categories.get(name, {})
        compressed = _metric_delta(
            int(base_item.get("compressed_bytes", 0)),
            int(cand_item.get("compressed_bytes", 0)),
        )
        uncompressed = _metric_delta(
            int(base_item.get("uncompressed_bytes", 0)),
            int(cand_item.get("uncompressed_bytes", 0)),
        )
        categories.append(
            {
                "name": name,
                "baseline_entries": int(base_item.get("entries", 0)),
                "candidate_entries": int(cand_item.get("entries", 0)),
                "baseline_compressed_bytes": compressed["baseline"],
                "candidate_compressed_bytes": compressed["candidate"],
                "delta_compressed_bytes": compressed["delta_bytes"],
                "delta_compressed_percent": compressed["delta_percent"],
                "baseline_uncompressed_bytes": uncompressed["baseline"],
                "candidate_uncompressed_bytes": uncompressed["candidate"],
                "delta_uncompressed_bytes": uncompressed["delta_bytes"],
                "delta_uncompressed_percent": uncompressed["delta_percent"],
            }
        )

    return {
        "schema_version": SCHEMA_VERSION,
        "compatible": True,
        "baseline": {
            "name": base_art["name"],
            "path": base_art.get("path"),
            "sha256": base_art["sha256"],
            "kind": base_art["kind"],
            "flavor": base_flavor,
            "abis": base_art["abis"],
        },
        "candidate": {
            "name": cand_art["name"],
            "path": cand_art.get("path"),
            "sha256": cand_art["sha256"],
            "kind": cand_art["kind"],
            "flavor": cand_flavor,
            "abis": cand_art["abis"],
        },
        "totals": totals,
        "categories": categories,
    }


def _mb(value: int) -> str:
    return f"{value / 1e6:.2f} MB"


def _bytes_mb(value: int) -> str:
    return f"{value:,} B ({_mb(value)})"


def _signed_bytes(value: int) -> str:
    return f"{value:+,} B ({value / 1e6:+.2f} MB)"


def _signed_percent(value: float | None) -> str:
    return "n/a" if value is None else f"{value:+.1f}%"


def _md_escape(text: str) -> str:
    return text.replace("|", "\\|").replace("\n", " ")


def render_single_markdown(report: dict[str, Any]) -> str:
    artifact = report["artifact"]
    totals = report["totals"]
    lines = [
        f"# Footprint report: {artifact['name']}",
        "",
        f"- Kind: `{artifact['kind']}`",
        f"- Flavor: `{artifact['flavor'] or 'unknown'}`",
        f"- ABIs: {', '.join(artifact['abis']) or 'none detected'}",
        f"- Entries: {artifact['entry_count']:,}",
        f"- SHA-256: `{artifact['sha256']}`",
        f"- Archive size (download): {_bytes_mb(totals['archive_size_bytes'])}",
        f"- Compressed entries: {_bytes_mb(totals['compressed_entries_bytes'])}",
        f"- Unpacked payload (install estimate): "
        f"{_bytes_mb(totals['uncompressed_entries_bytes'])}",
        f"- Archive overhead (headers/signing/alignment): "
        f"{_bytes_mb(totals['archive_overhead_bytes'])}",
        "",
        "## Component breakdown",
        "",
        "Categories are mutually exclusive. Unpacked bytes are a payload "
        "estimate, not measured on-device installed storage.",
        "",
        "| Component | Entries | Compressed | Uncompressed |",
        "|---|---:|---:|---:|",
    ]
    for item in report["categories"]:
        if item["entries"] == 0:
            continue
        lines.append(
            f"| {_md_escape(item['name'])} | {item['entries']:,} "
            f"| {_bytes_mb(item['compressed_bytes'])} "
            f"| {_bytes_mb(item['uncompressed_bytes'])} |"
        )
    lines.extend(
        [
            f"| **Entry total** | **{artifact['entry_count']:,}** "
            f"| **{_bytes_mb(totals['compressed_entries_bytes'])}** "
            f"| **{_bytes_mb(totals['uncompressed_entries_bytes'])}** |",
            f"| Archive overhead | — "
            f"| {_bytes_mb(totals['archive_overhead_bytes'])} | — |",
            f"| **Archive file size** | — "
            f"| **{_bytes_mb(totals['archive_size_bytes'])}** | — |",
        ]
    )

    if report["largest_entries"]:
        lines.extend(
            [
                "",
                "## Largest entries",
                "",
                "| Entry | Compressed | Uncompressed |",
                "|---|---:|---:|",
            ]
        )
        for entry in report["largest_entries"]:
            lines.append(
                f"| `{_md_escape(entry['path'])}` "
                f"| {_bytes_mb(entry['compressed_bytes'])} "
                f"| {_bytes_mb(entry['uncompressed_bytes'])} |"
            )
    return "\n".join(lines) + "\n"


def render_collection_markdown(collection: dict[str, Any]) -> str:
    artifacts = collection["artifacts"]
    lines = [
        "# Artifact discovery report",
        "",
        f"- Root: `{collection.get('root', 'n/a')}`",
        f"- Artifacts: {len(artifacts)}",
    ]
    duplicates = collection.get("duplicates", [])
    if duplicates:
        lines.extend(["", "## Duplicate artifacts", ""])
        for duplicate in duplicates:
            lines.append(f"- `{duplicate['sha256']}`:")
            for path in duplicate["paths"]:
                lines.append(f"  - `{path}`")
    for report in artifacts:
        lines.extend(["", "---", "", render_single_markdown(report).rstrip()])
    return "\n".join(lines) + "\n"


def render_comparison_markdown(comparison: dict[str, Any]) -> str:
    baseline = comparison["baseline"]
    candidate = comparison["candidate"]
    totals = comparison["totals"]
    lines = [
        "# Artifact size comparison",
        "",
        f"- Baseline: `{baseline['name']}` (`{baseline['sha256'][:12]}…`)",
        f"- Candidate: `{candidate['name']}` (`{candidate['sha256'][:12]}…`)",
        f"- Kind: `{baseline['kind']}`",
        f"- Flavor: `{baseline['flavor'] or 'unknown'}`",
        f"- ABIs: {', '.join(baseline['abis']) or 'none detected'}",
        "",
        "## Totals",
        "",
        "| Metric | Baseline | Candidate | Delta | Delta % |",
        "|---|---:|---:|---:|---:|",
    ]
    labels = {
        "archive_size_bytes": "Archive file size (download)",
        "compressed_entries_bytes": "Compressed entries",
        "uncompressed_entries_bytes": "Unpacked payload estimate",
        "archive_overhead_bytes": "Archive overhead",
    }
    for key, label in labels.items():
        metric = totals[key]
        lines.append(
            f"| {label} | {_bytes_mb(metric['baseline'])} "
            f"| {_bytes_mb(metric['candidate'])} "
            f"| {_signed_bytes(metric['delta_bytes'])} "
            f"| {_signed_percent(metric['delta_percent'])} |"
        )

    lines.extend(
        [
            "",
            "## Component deltas",
            "",
            "| Component | Compressed baseline | Compressed candidate "
            "| Δ compressed | Δ % | Unpacked baseline | Unpacked candidate "
            "| Δ unpacked |",
            "|---|---:|---:|---:|---:|---:|---:|---:|",
        ]
    )
    for item in comparison["categories"]:
        if (
            item["baseline_compressed_bytes"] == 0
            and item["candidate_compressed_bytes"] == 0
            and item["baseline_uncompressed_bytes"] == 0
            and item["candidate_uncompressed_bytes"] == 0
        ):
            continue
        lines.append(
            f"| {_md_escape(item['name'])} "
            f"| {_bytes_mb(item['baseline_compressed_bytes'])} "
            f"| {_bytes_mb(item['candidate_compressed_bytes'])} "
            f"| {_signed_bytes(item['delta_compressed_bytes'])} "
            f"| {_signed_percent(item['delta_compressed_percent'])} "
            f"| {_bytes_mb(item['baseline_uncompressed_bytes'])} "
            f"| {_bytes_mb(item['candidate_uncompressed_bytes'])} "
            f"| {_signed_bytes(item['delta_uncompressed_bytes'])} |"
        )
    return "\n".join(lines) + "\n"


def _emit(text: str, output: Path | None) -> None:
    if output is None:
        sys.stdout.write(text)
        return
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(text, encoding="utf-8")


def _load_report(path: str | Path) -> dict[str, Any]:
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except OSError as exc:
        raise ReportError(f"cannot read report {path}: {exc}") from exc
    except json.JSONDecodeError as exc:
        raise ReportError(f"invalid JSON report {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise ReportError(f"report {path} is not a JSON object")
    return data


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Measure APK/AAB footprint and compare release reports."
    )
    parser.add_argument(
        "artifacts",
        nargs="*",
        help="APK/AAB file(s) to report on",
    )
    parser.add_argument(
        "--discover",
        action="store_true",
        help="analyze all .apk/.aab files under --source-root",
    )
    parser.add_argument(
        "--source-root",
        default="build/app/outputs",
        help="root directory for --discover (default: build/app/outputs)",
    )
    parser.add_argument(
        "--compare",
        nargs=2,
        metavar=("BASELINE.json", "CANDIDATE.json"),
        help="compare two single-artifact JSON reports",
    )
    parser.add_argument(
        "--format",
        choices=("markdown", "json"),
        default="markdown",
        help="output format (default: markdown)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        help="write output to a file instead of stdout",
    )
    parser.add_argument(
        "--top",
        type=int,
        default=20,
        help="largest entries to include in each single report (default: 20)",
    )
    args = parser.parse_args(argv)

    try:
        if args.top < 0:
            raise ReportError("--top must be >= 0")
        if args.compare:
            if args.artifacts or args.discover:
                raise ReportError("--compare cannot be combined with artifacts or --discover")
            baseline = _load_report(args.compare[0])
            candidate = _load_report(args.compare[1])
            comparison = compare_reports(baseline, candidate)
            if args.format == "json":
                text = json.dumps(comparison, indent=2) + "\n"
            else:
                text = render_comparison_markdown(comparison)
            _emit(text, args.output)
            return 0

        if args.discover:
            if args.artifacts:
                raise ReportError("--discover cannot be combined with artifact paths")
            collection = discover_artifacts(args.source_root, top_n=args.top)
            if args.format == "json":
                text = json.dumps(collection, indent=2) + "\n"
            else:
                text = render_collection_markdown(collection)
            _emit(text, args.output)
            return 0

        if not args.artifacts:
            parser.error("provide an artifact, --discover, or --compare")
        reports = [
            analyze_artifact(path, top_n=args.top) for path in args.artifacts
        ]
        if len(reports) == 1:
            if args.format == "json":
                text = json.dumps(reports[0], indent=2) + "\n"
            else:
                text = render_single_markdown(reports[0])
        else:
            collection = {
                "schema_version": SCHEMA_VERSION,
                "root": None,
                "artifacts": reports,
                "duplicates": [],
            }
            if args.format == "json":
                text = json.dumps(collection, indent=2) + "\n"
            else:
                text = render_collection_markdown(collection)
        _emit(text, args.output)
        return 0
    except ReportError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())

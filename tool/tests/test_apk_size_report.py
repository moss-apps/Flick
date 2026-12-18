import contextlib
import io
import json
import shutil
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

TOOL_DIR = Path(__file__).resolve().parents[1]
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import apk_size_report as report  # noqa: E402


FIXED_TIME = (2020, 1, 1, 0, 0, 0)


def write_zip(path: Path, entries: list[tuple[str, bytes, int]]) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w") as archive:
        for name, data, compress_type in entries:
            info = zipfile.ZipInfo(name, date_time=FIXED_TIME)
            info.compress_type = compress_type
            archive.writestr(info, data)
    return path


def categories_by_name(analysis: dict) -> dict[str, dict]:
    return {item["name"]: item for item in analysis["categories"]}


class ApkSizeReportTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_apk_categories_totals_and_overhead(self) -> None:
        data = b"x" * 4096
        stored_entry = b"flush zip buffer" * 4
        apk = write_zip(
            self.root / "app-full-release.apk",
            [
                ("lib/arm64-v8a/libapp.so", data, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libflutter.so", data, zipfile.ZIP_DEFLATED),
                (
                    "lib/arm64-v8a/librust_lib_flick_player.so",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                ("lib/arm64-v8a/libdiscord_partner_sdk.so", data, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libisar.so", data, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libflick_discord.so", data, zipfile.ZIP_DEFLATED),
                ("classes.dex", data, zipfile.ZIP_DEFLATED),
                ("classes2.dex", data, zipfile.ZIP_DEFLATED),
                (
                    "com/atilika/kuromoji/ipadic/tokenInfoDictionary.bin",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                (
                    "assets/flutter_assets/fonts/MaterialIcons-Regular.otf",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                (
                    "assets/flutter_assets/packages/lucide_icons_flutter/assets/lucide.ttf",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                (
                    "assets/flutter_assets/packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                (
                    "assets/flutter_assets/assets/fonts/GoogleSansFlex-Regular.ttf",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                ("res/layout/foo.xml", data, zipfile.ZIP_DEFLATED),
                ("resources.arsc", data, zipfile.ZIP_DEFLATED),
                (
                    "assets/flutter_assets/assets/autoeq/autoeq_catalog.json",
                    data,
                    zipfile.ZIP_DEFLATED,
                ),
                ("META-INF/MANIFEST.MF", data, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/extra_uncompressed.dat", stored_entry, zipfile.ZIP_STORED),
            ],
        )

        analysis = report.analyze_artifact(apk, top_n=20)
        artifact = analysis["artifact"]
        totals = analysis["totals"]
        cats = categories_by_name(analysis)

        self.assertEqual(artifact["kind"], "apk")
        self.assertEqual(artifact["flavor"], "full")
        self.assertEqual(artifact["abis"], ["arm64-v8a"])
        self.assertEqual(artifact["entry_count"], 18)
        self.assertEqual(artifact["sha256"], report.sha256_file(apk))
        self.assertEqual(artifact["size_bytes"], apk.stat().st_size)

        self.assertEqual(cats["Dart AOT"]["entries"], 1)
        self.assertEqual(cats["Flutter engine"]["entries"], 1)
        self.assertEqual(cats["Rust audio engine"]["entries"], 1)
        self.assertEqual(cats["Android DEX"]["entries"], 2)
        self.assertEqual(cats["Kuromoji dictionary"]["entries"], 1)
        self.assertEqual(cats["Discord SDK"]["entries"], 2)
        self.assertEqual(cats["Material icons"]["entries"], 1)
        self.assertEqual(cats["Lucide fonts"]["entries"], 2)
        self.assertEqual(cats["Other fonts"]["entries"], 1)
        self.assertEqual(cats["Android resources"]["entries"], 2)
        self.assertEqual(cats["Flutter assets"]["entries"], 1)
        self.assertEqual(cats["Remaining entries"]["entries"], 2)

        # Extra stored entry is classified as remaining; its compressed and
        # uncompressed sizes are identical.
        stored = [i for i in analysis["largest_entries"] if i["path"].endswith(".dat")]
        self.assertEqual(len(stored), 1)
        self.assertEqual(stored[0]["compressed_bytes"], len(stored_entry))
        self.assertEqual(stored[0]["uncompressed_bytes"], len(stored_entry))

        # Every archive entry is counted exactly once.
        self.assertEqual(sum(c["entries"] for c in analysis["categories"]), 18)
        self.assertEqual(
            sum(c["compressed_bytes"] for c in analysis["categories"]),
            totals["compressed_entries_bytes"],
        )
        self.assertEqual(
            sum(c["uncompressed_bytes"] for c in analysis["categories"]),
            totals["uncompressed_entries_bytes"],
        )
        self.assertEqual(
            totals["archive_size_bytes"], totals["compressed_entries_bytes"]
            + totals["archive_overhead_bytes"]
        )
        self.assertGreater(totals["archive_overhead_bytes"], 0)
        self.assertEqual(len(analysis["largest_entries"]), 18)

    def test_stored_entries_report_equal_compressed_and_uncompressed(self) -> None:
        payload = b"stored payload" * 10
        apk = write_zip(
            self.root / "app-play-release.apk",
            [
                ("lib/arm64-v8a/libapp.so", payload, zipfile.ZIP_STORED),
                ("classes.dex", payload, zipfile.ZIP_DEFLATED),
            ],
        )
        analysis = report.analyze_artifact(apk)
        cats = categories_by_name(analysis)
        self.assertEqual(cats["Dart AOT"]["compressed_bytes"], len(payload))
        self.assertEqual(cats["Dart AOT"]["uncompressed_bytes"], len(payload))
        self.assertEqual(
            analysis["totals"]["archive_size_bytes"],
            apk.stat().st_size,
        )

    def test_multiple_abis_and_flavor_detection(self) -> None:
        payload = b"abi" * 100
        apk = write_zip(
            self.root / "flick_official-play-release.apk",
            [
                ("lib/arm64-v8a/libapp.so", payload, zipfile.ZIP_DEFLATED),
                ("lib/armeabi-v7a/libapp.so", payload, zipfile.ZIP_DEFLATED),
                ("lib/x86_64/libapp.so", payload, zipfile.ZIP_DEFLATED),
                ("classes.dex", payload, zipfile.ZIP_DEFLATED),
                ("classes2.dex", payload, zipfile.ZIP_DEFLATED),
            ],
        )
        analysis = report.analyze_artifact(apk)
        self.assertEqual(
            analysis["artifact"]["abis"],
            ["arm64-v8a", "armeabi-v7a", "x86_64"],
        )
        self.assertEqual(analysis["artifact"]["flavor"], "play")
        cats = categories_by_name(analysis)
        self.assertEqual(cats["Dart AOT"]["entries"], 3)
        self.assertEqual(cats["Android DEX"]["entries"], 2)

    def test_aab_module_prefixes(self) -> None:
        payload = b"aab" * 100
        aab = write_zip(
            self.root / "app-play-release.aab",
            [
                ("base/dex/classes.dex", payload, zipfile.ZIP_DEFLATED),
                ("base/lib/arm64-v8a/libapp.so", payload, zipfile.ZIP_DEFLATED),
                (
                    "base/lib/arm64-v8a/libdiscord_partner_sdk.so",
                    payload,
                    zipfile.ZIP_DEFLATED,
                ),
                (
                    "base/root/com/atilika/kuromoji/ipadic/characterDefinitions.bin",
                    payload,
                    zipfile.ZIP_DEFLATED,
                ),
                (
                    "base/assets/flutter_assets/fonts/MaterialIcons-Regular.otf",
                    payload,
                    zipfile.ZIP_DEFLATED,
                ),
                ("base/res/layout/foo.xml", payload, zipfile.ZIP_DEFLATED),
                ("base/manifest/AndroidManifest.xml", payload, zipfile.ZIP_DEFLATED),
                ("base/resources.arsc", payload, zipfile.ZIP_DEFLATED),
            ],
        )
        analysis = report.analyze_artifact(aab)
        self.assertEqual(analysis["artifact"]["kind"], "aab")
        self.assertEqual(analysis["artifact"]["flavor"], "play")
        self.assertEqual(analysis["artifact"]["abis"], ["arm64-v8a"])
        cats = categories_by_name(analysis)
        self.assertEqual(cats["Android DEX"]["entries"], 1)
        self.assertEqual(cats["Dart AOT"]["entries"], 1)
        self.assertEqual(cats["Discord SDK"]["entries"], 1)
        self.assertEqual(cats["Kuromoji dictionary"]["entries"], 1)
        self.assertEqual(cats["Material icons"]["entries"], 1)
        self.assertEqual(cats["Android resources"]["entries"], 3)

    def test_discovery_flags_identical_duplicates(self) -> None:
        payload = b"same archive bytes" * 100
        first = write_zip(
            self.root / "a" / "max" / "app-full-release.apk",
            [("classes.dex", payload, zipfile.ZIP_DEFLATED)],
        )
        second = self.root / "b" / "max" / "copy-full-release.apk"
        second.parent.mkdir(parents=True)
        shutil.copy2(first, second)
        third = write_zip(
            self.root / "c" / "app-play-release.apk",
            [("classes.dex", b"different" * 100, zipfile.ZIP_DEFLATED)],
        )
        collection = report.discover_artifacts(self.root)
        self.assertEqual(len(collection["artifacts"]), 3)
        self.assertEqual(len(collection["duplicates"]), 1)
        duplicate_paths = collection["duplicates"][0]["paths"]
        self.assertEqual(
            {Path(p).name for p in duplicate_paths},
            {"app-full-release.apk", "copy-full-release.apk"},
        )
        self.assertNotIn(str(third), duplicate_paths)

    def test_corrupt_archive_and_missing_artifact_return_nonzero(self) -> None:
        corrupt = self.root / "broken.apk"
        corrupt.write_bytes(b"not a zip archive")
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            code = report.main([str(corrupt)])
        self.assertEqual(code, 2)
        self.assertIn("cannot read archive", stderr.getvalue())

        missing = self.root / "missing.apk"
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            code = report.main([str(missing)])
        self.assertEqual(code, 2)
        self.assertIn("artifact not found", stderr.getvalue())

    def test_comparison_deltas_and_categories(self) -> None:
        baseline_path = write_zip(
            self.root / "baseline" / "app-full-release.apk",
            [
                ("lib/arm64-v8a/libapp.so", b"A" * 1000, zipfile.ZIP_STORED),
                ("classes.dex", b"C" * 500, zipfile.ZIP_STORED),
            ],
        )
        candidate_path = write_zip(
            self.root / "candidate" / "app-full-release.apk",
            [
                ("lib/arm64-v8a/libapp.so", b"B" * 1600, zipfile.ZIP_STORED),
                ("classes.dex", b"C" * 500, zipfile.ZIP_STORED),
                ("classes2.dex", b"D" * 200, zipfile.ZIP_STORED),
            ],
        )
        baseline = report.analyze_artifact(baseline_path)
        candidate = report.analyze_artifact(candidate_path)
        comparison = report.compare_reports(baseline, candidate)

        self.assertTrue(comparison["compatible"])
        totals = comparison["totals"]
        self.assertEqual(
            totals["archive_size_bytes"]["delta_bytes"],
            candidate["totals"]["archive_size_bytes"]
            - baseline["totals"]["archive_size_bytes"],
        )
        expected_archive_pct = (
            (candidate["totals"]["archive_size_bytes"]
             - baseline["totals"]["archive_size_bytes"])
            / baseline["totals"]["archive_size_bytes"] * 100
        )
        self.assertAlmostEqual(
            totals["archive_size_bytes"]["delta_percent"], expected_archive_pct
        )
        self.assertEqual(
            totals["compressed_entries_bytes"]["baseline"],
            1500,
        )
        self.assertEqual(
            totals["compressed_entries_bytes"]["candidate"],
            2300,
        )
        self.assertEqual(totals["compressed_entries_bytes"]["delta_bytes"], 800)
        self.assertAlmostEqual(
            totals["compressed_entries_bytes"]["delta_percent"],
            800 / 1500 * 100,
        )

        cats = {item["name"]: item for item in comparison["categories"]}
        dart = cats["Dart AOT"]
        self.assertEqual(dart["delta_compressed_bytes"], 600)
        self.assertAlmostEqual(dart["delta_compressed_percent"], 60.0)
        self.assertEqual(dart["delta_uncompressed_bytes"], 600)
        self.assertEqual(cats["Android DEX"]["delta_compressed_bytes"], 200)
        self.assertAlmostEqual(cats["Android DEX"]["delta_compressed_percent"], 40.0)
        self.assertEqual(cats["Kuromoji dictionary"]["baseline_compressed_bytes"], 0)
        self.assertIsNone(cats["Kuromoji dictionary"]["delta_compressed_percent"])

        markdown = report.render_comparison_markdown(comparison)
        self.assertIn("# Artifact size comparison", markdown)
        self.assertIn("Dart AOT", markdown)

    def test_comparison_rejects_incompatible_artifacts(self) -> None:
        payload = b"x" * 100
        full_apk = write_zip(
            self.root / "app-full-release.apk",
            [
                ("classes.dex", payload, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libapp.so", payload, zipfile.ZIP_DEFLATED),
            ],
        )
        play_apk = write_zip(
            self.root / "app-play-release.apk",
            [
                ("classes.dex", payload, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libapp.so", payload, zipfile.ZIP_DEFLATED),
            ],
        )
        universal_apk = write_zip(
            self.root / "app-full-universal.apk",
            [
                ("classes.dex", payload, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libapp.so", payload, zipfile.ZIP_DEFLATED),
                ("lib/armeabi-v7a/libapp.so", payload, zipfile.ZIP_DEFLATED),
            ],
        )
        aab = write_zip(
            self.root / "app-full-release.aab",
            [("base/dex/classes.dex", payload, zipfile.ZIP_DEFLATED)],
        )
        full = report.analyze_artifact(full_apk)
        play = report.analyze_artifact(play_apk)
        universal = report.analyze_artifact(universal_apk)
        bundle = report.analyze_artifact(aab)

        with self.assertRaisesRegex(report.ReportError, "incompatible artifacts"):
            report.compare_reports(full, play)
        with self.assertRaisesRegex(report.ReportError, "incompatible artifacts"):
            report.compare_reports(full, universal)
        with self.assertRaisesRegex(report.ReportError, "incompatible artifacts"):
            report.compare_reports(full, bundle)

    def test_cli_writes_json_report_and_compare_output(self) -> None:
        apk = write_zip(
            self.root / "app-full-release.apk",
            [
                ("classes.dex", b"z" * 200, zipfile.ZIP_DEFLATED),
                ("lib/arm64-v8a/libapp.so", b"y" * 200, zipfile.ZIP_DEFLATED),
            ],
        )
        json_out = self.root / "report.json"
        code = report.main([str(apk), "--format", "json", "--output", str(json_out)])
        self.assertEqual(code, 0)
        data = json.loads(json_out.read_text(encoding="utf-8"))
        self.assertEqual(data["artifact"]["name"], "app-full-release.apk")
        self.assertEqual(data["schema_version"], report.SCHEMA_VERSION)

        compare_out = self.root / "compare.json"
        code = report.main(
            [
                "--compare",
                str(json_out),
                str(json_out),
                "--format",
                "json",
                "--output",
                str(compare_out),
            ]
        )
        self.assertEqual(code, 0)
        comparison = json.loads(compare_out.read_text(encoding="utf-8"))
        self.assertEqual(comparison["totals"]["archive_size_bytes"]["delta_bytes"], 0)


if __name__ == "__main__":
    unittest.main()

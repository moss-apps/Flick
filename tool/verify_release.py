#!/usr/bin/env python3
"""Verify staged Flick release artifacts without uploading or installing them.

The verifier reads ``reports/build-manifest.json`` from a release staging
directory and checks package identity, versions, signing certificates, packaged
ABIs, required native libraries, distribution permissions, 16 KB ELF page
alignment, checksum files, and updater-compatible filenames.

Usage:
    python3 tool/verify_release.py build/releases/0.25.0-beta.1
    python3 tool/verify_release.py build/releases/0.25.0-beta.1 --format json
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET
import zipfile
from dataclasses import dataclass, field
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Mapping, Sequence

SCHEMA_VERSION = 1

RELEASE_PACKAGE = "com.mossapps.flick"
CANARY_PACKAGE = "com.mossapps.flick.canary"

PERMISSION_MANAGE_EXTERNAL_STORAGE = "android.permission.MANAGE_EXTERNAL_STORAGE"
PERMISSION_ANDROID_AUTO = "androidx.car.app.MEDIA_TEMPLATES"
PERMISSION_REQUEST_INSTALL_PACKAGES = "android.permission.REQUEST_INSTALL_PACKAGES"

ANDROID_NS = "http://schemas.android.com/apk/res/android"

REQUIRED_NATIVE_LIBS = (
    "libapp.so",
    "libflutter.so",
    "librust_lib_flick_player.so",
    "libflick_discord.so",
)
DISCORD_SDK_LIB = "libdiscord_partner_sdk.so"

SIXTEEN_KB = 16 * 1024
SIXTEEN_KB_ABIS = {"arm64-v8a", "x86_64"}

SHA256_RE = re.compile(r"^[0-9a-f]{64}$")
CHECKSUM_LINE_RE = re.compile(r"^([0-9a-fA-F]{64})\s+[* ]?(.+?)\s*$")
APK_PACKAGE_RE = re.compile(
    r"^package:\s+name='([^']+)'\s+versionCode='([^']+)'\s+versionName='([^']*)'",
    re.MULTILINE,
)
APK_PERMISSION_RE = re.compile(
    r"^uses-permission(?:-sdk-\d+)?:\s+name='([^']+)'", re.MULTILINE
)
APK_LABEL_RE = re.compile(r"^application-label:'([^']*)'", re.MULTILINE)
APK_MIN_SDK_RE = re.compile(r"^minSdkVersion:'([^']+)'", re.MULTILINE)
CERT_SHA256_RE = re.compile(r"SHA-?256:?\s*([0-9a-fA-F:]{64,})", re.IGNORECASE)
APKSIGNER_SHA256_RE = re.compile(
    r"Signer #1 certificate SHA-256 digest:\s*([0-9a-fA-F:]+)", re.IGNORECASE
)


class VerificationError(Exception):
    """User-facing verification failure."""


@dataclass
class CommandResult:
    args: list[str]
    returncode: int
    stdout: str = ""
    stderr: str = ""

    @property
    def ok(self) -> bool:
        return self.returncode == 0


class CommandRunner:
    """Run host commands and capture output without raising for missing tools."""

    def run(
        self,
        args: Sequence[str],
        cwd: Path | None = None,
        timeout: int | None = None,
    ) -> CommandResult:
        command = [str(arg) for arg in args]
        try:
            completed = subprocess.run(
                command,
                cwd=str(cwd) if cwd is not None else None,
                capture_output=True,
                text=True,
                timeout=timeout,
                check=False,
            )
            return CommandResult(
                command,
                completed.returncode,
                completed.stdout or "",
                completed.stderr or "",
            )
        except FileNotFoundError:
            return CommandResult(command, 127, "", f"command not found: {command[0]}")
        except subprocess.TimeoutExpired:
            return CommandResult(command, 124, "", f"command timed out: {command[0]}")
        except OSError as exc:
            return CommandResult(command, 126, "", str(exc))


@dataclass
class Toolchain:
    aapt2: str | None = None
    apksigner: str | None = None
    jarsigner: str | None = None
    keytool: str | None = None
    java: str | None = None
    bundletool: tuple[str, ...] | None = None
    issues: list[str] = field(default_factory=list)


def read_properties(path: Path) -> dict[str, str]:
    """Read a small Java-style .properties file."""
    properties: dict[str, str] = {}
    if not path.is_file():
        return properties
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith(("#", "!")):
            continue
        separator = None
        for candidate in ("=", ":"):
            index = line.find(candidate)
            if index != -1 and (separator is None or index < separator):
                separator = index
        if separator is None:
            continue
        key = line[:separator].strip()
        value = line[separator + 1 :].strip()
        if key:
            properties[key] = value
    return properties


def normalize_sha256(value: str) -> str:
    digest = value.replace(":", "").replace(" ", "").strip().lower()
    if not SHA256_RE.match(digest):
        raise VerificationError(f"not a SHA-256 digest: {value!r}")
    return digest


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _version_key(name: str) -> tuple[int, ...]:
    parts = re.findall(r"\d+", name)
    return tuple(int(part) for part in parts)


def discover_toolchain(
    repo_root: Path, env: Mapping[str, str] | None = None
) -> Toolchain:
    """Locate Android, Java, and bundletool executables from the environment."""
    environment = os.environ if env is None else env
    toolchain = Toolchain()

    local_properties = read_properties(repo_root / "android" / "local.properties")
    sdk_value = (
        environment.get("ANDROID_HOME")
        or environment.get("ANDROID_SDK_ROOT")
        or local_properties.get("sdk.dir")
    )
    if not sdk_value:
        toolchain.issues.append(
            "Android SDK not found (set ANDROID_HOME/ANDROID_SDK_ROOT or sdk.dir)"
        )
    else:
        sdk = Path(sdk_value).expanduser()
        if not sdk.is_dir():
            toolchain.issues.append(f"Android SDK directory not found: {sdk}")
        else:
            build_tools = sdk / "build-tools"
            candidates = (
                sorted(
                    (path for path in build_tools.iterdir() if path.is_dir()),
                    key=lambda item: _version_key(item.name),
                    reverse=True,
                )
                if build_tools.is_dir()
                else []
            )
            for candidate in candidates:
                aapt2 = candidate / "aapt2"
                apksigner = candidate / "apksigner"
                if aapt2.is_file() and apksigner.is_file():
                    toolchain.aapt2 = str(aapt2)
                    toolchain.apksigner = str(apksigner)
                    break
            if toolchain.aapt2 is None:
                toolchain.issues.append(
                    f"aapt2/apksigner not found under {build_tools}"
                )

    java_home = environment.get("JAVA_HOME")
    java_bin = Path(java_home).expanduser() / "bin" if java_home else None
    path_value = environment.get("PATH")

    def find_java_tool(name: str) -> str | None:
        if java_bin is not None:
            local = java_bin / name
            if local.is_file():
                return str(local)
        return shutil.which(name, path=path_value)

    toolchain.java = find_java_tool("java")
    toolchain.keytool = find_java_tool("keytool")
    toolchain.jarsigner = find_java_tool("jarsigner")
    for label, value in (
        ("java", toolchain.java),
        ("keytool", toolchain.keytool),
        ("jarsigner", toolchain.jarsigner),
    ):
        if value is None:
            toolchain.issues.append(f"{label} not found")

    bundletool: tuple[str, ...] | None = None
    bundletool_jar = environment.get("BUNDLETOOL_JAR")
    if bundletool_jar:
        jar_path = Path(bundletool_jar).expanduser()
        if jar_path.is_file():
            if toolchain.java:
                bundletool = (toolchain.java, "-jar", str(jar_path))
            else:
                toolchain.issues.append(
                    "BUNDLETOOL_JAR is set but java is unavailable"
                )
        else:
            toolchain.issues.append(f"BUNDLETOOL_JAR not found: {jar_path}")

    if bundletool is None:
        bundletool_bin = environment.get("BUNDLETOOL") or shutil.which(
            "bundletool", path=path_value
        )
        if bundletool_bin:
            binary_path = Path(bundletool_bin).expanduser()
            if binary_path.is_file():
                if binary_path.suffix.lower() == ".jar":
                    if toolchain.java:
                        bundletool = (toolchain.java, "-jar", str(binary_path))
                    else:
                        toolchain.issues.append(
                            "bundletool JAR is set but java is unavailable"
                        )
                else:
                    bundletool = (str(binary_path),)
            else:
                toolchain.issues.append(f"bundletool not found: {binary_path}")

    if bundletool is None:
        home = Path(environment.get("HOME", str(Path.home()))).expanduser()
        jars = sorted(
            home.glob(
                ".dotnet/packs/Microsoft.Android.Sdk.Linux/*/tools/bundletool.jar"
            ),
            key=lambda item: _version_key(item.parent.parent.name),
            reverse=True,
        )
        for jar_path in jars:
            if jar_path.is_file() and toolchain.java:
                bundletool = (toolchain.java, "-jar", str(jar_path))
                break

    if bundletool is None:
        toolchain.issues.append(
            "bundletool not found (install it or set BUNDLETOOL_JAR)"
        )
    toolchain.bundletool = bundletool
    return toolchain


def keystore_sha256(
    toolchain: Toolchain,
    keystore_path: Path,
    store_password: str,
    key_alias: str,
    runner: CommandRunner,
    store_type: str | None = None,
) -> str:
    """Read the SHA-256 fingerprint of a signing key without printing secrets."""
    if not toolchain.keytool:
        raise VerificationError("keytool not found")
    if not keystore_path.is_file():
        raise VerificationError(f"keystore not found: {keystore_path}")
    command = [
        toolchain.keytool,
        "-J-Duser.language=en",
        "-J-Duser.country=US",
        "-list",
        "-v",
        "-keystore",
        str(keystore_path),
        "-storepass",
        store_password,
        "-alias",
        key_alias,
    ]
    if store_type:
        command.extend(["-storetype", store_type])
    result = runner.run(command)
    if not result.ok:
        detail = (result.stderr or result.stdout).strip().splitlines()
        suffix = f": {detail[-1]}" if detail else ""
        raise VerificationError(f"keytool failed for {keystore_path}{suffix}")
    match = CERT_SHA256_RE.search(result.stdout)
    if not match:
        raise VerificationError(f"no SHA-256 fingerprint in keytool output for {keystore_path}")
    return normalize_sha256(match.group(1))


def inspect_manifest_apk(
    apk_path: Path, toolchain: Toolchain, runner: CommandRunner
) -> dict[str, Any]:
    if not toolchain.aapt2:
        raise VerificationError("aapt2 not found")
    result = runner.run([toolchain.aapt2, "dump", "badging", str(apk_path)])
    if not result.ok:
        raise VerificationError(
            f"aapt2 dump badging failed for {apk_path}: "
            f"{(result.stderr or result.stdout).strip()}"
        )
    package_match = APK_PACKAGE_RE.search(result.stdout)
    if not package_match:
        raise VerificationError(f"could not parse package metadata from {apk_path}")
    permissions = sorted(set(APK_PERMISSION_RE.findall(result.stdout)))
    label_match = APK_LABEL_RE.search(result.stdout)
    min_sdk_match = APK_MIN_SDK_RE.search(result.stdout)
    try:
        version_code = int(package_match.group(2))
    except ValueError as exc:
        raise VerificationError(f"invalid versionCode in {apk_path}") from exc
    return {
        "package": package_match.group(1),
        "version_code": version_code,
        "version_name": package_match.group(3),
        "permissions": permissions,
        "label": label_match.group(1) if label_match else None,
        "min_sdk": min_sdk_match.group(1) if min_sdk_match else None,
    }


def inspect_manifest_aab(
    aab_path: Path, toolchain: Toolchain, runner: CommandRunner
) -> dict[str, Any]:
    if not toolchain.bundletool:
        raise VerificationError("bundletool not found")
    result = runner.run(
        [*toolchain.bundletool, "dump", "manifest", "--bundle", str(aab_path)]
    )
    if not result.ok:
        raise VerificationError(
            f"bundletool dump manifest failed for {aab_path}: "
            f"{(result.stderr or result.stdout).strip()}"
        )
    xml_start = result.stdout.find("<manifest")
    if xml_start == -1:
        raise VerificationError(f"no manifest XML in bundletool output for {aab_path}")
    try:
        root = ET.fromstring(result.stdout[xml_start:])
    except ET.ParseError as exc:
        raise VerificationError(f"invalid manifest XML from {aab_path}: {exc}") from exc

    def android_attr(element: ET.Element, name: str) -> str | None:
        return element.attrib.get(f"{{{ANDROID_NS}}}{name}") or element.attrib.get(name)

    package = root.attrib.get("package")
    version_code_raw = android_attr(root, "versionCode")
    version_name = android_attr(root, "versionName") or ""
    if not package or version_code_raw is None:
        raise VerificationError(f"manifest missing package/versionCode in {aab_path}")
    try:
        version_code = int(version_code_raw)
    except ValueError as exc:
        raise VerificationError(f"invalid versionCode in {aab_path}") from exc
    permissions = sorted(
        {
            permission
            for element in root.findall("uses-permission")
            if (permission := android_attr(element, "name"))
        }
    )
    min_sdk_element = root.find("uses-sdk")
    min_sdk = android_attr(min_sdk_element, "minSdkVersion") if min_sdk_element is not None else None
    return {
        "package": package,
        "version_code": version_code,
        "version_name": version_name,
        "permissions": permissions,
        "label": None,
        "min_sdk": min_sdk,
    }


def verify_signature(
    artifact_path: Path, kind: str, toolchain: Toolchain, runner: CommandRunner
) -> str:
    """Verify the archive signature and return the signer certificate SHA-256."""
    if kind == "apk":
        if not toolchain.apksigner:
            raise VerificationError("apksigner not found")
        result = runner.run(
            [toolchain.apksigner, "verify", "--verbose", "--print-certs", str(artifact_path)]
        )
        if not result.ok:
            raise VerificationError(
                f"apksigner failed for {artifact_path}: "
                f"{(result.stderr or result.stdout).strip()}"
            )
        match = APKSIGNER_SHA256_RE.search(result.stdout + "\n" + result.stderr)
        if not match:
            raise VerificationError(f"no signer certificate digest in apksigner output for {artifact_path}")
        return normalize_sha256(match.group(1))

    if kind == "aab":
        if not toolchain.jarsigner or not toolchain.keytool:
            raise VerificationError("jarsigner/keytool not found")
        result = runner.run([toolchain.jarsigner, "-verify", str(artifact_path)])
        combined = result.stdout + "\n" + result.stderr
        if not result.ok or "jar verified" not in combined.lower():
            raise VerificationError(
                f"jarsigner verification failed for {artifact_path}: "
                f"{(result.stderr or result.stdout).strip()}"
            )
        printcert = runner.run([toolchain.keytool, "-printcert", "-jarfile", str(artifact_path)])
        if not printcert.ok:
            raise VerificationError(
                f"keytool -printcert failed for {artifact_path}: "
                f"{(printcert.stderr or printcert.stdout).strip()}"
            )
        match = CERT_SHA256_RE.search(printcert.stdout)
        if not match:
            raise VerificationError(f"no signer certificate digest in keytool output for {artifact_path}")
        return normalize_sha256(match.group(1))

    raise VerificationError(f"unsupported artifact kind for signing: {kind}")


def permission_expectations(flavor: str) -> tuple[set[str], set[str]]:
    """Return (required, forbidden) permissions for a flavor."""
    if flavor == "full":
        return (
            {PERMISSION_MANAGE_EXTERNAL_STORAGE, PERMISSION_ANDROID_AUTO},
            {PERMISSION_REQUEST_INSTALL_PACKAGES},
        )
    if flavor == "play":
        return (
            set(),
            {
                PERMISSION_MANAGE_EXTERNAL_STORAGE,
                PERMISSION_ANDROID_AUTO,
                PERMISSION_REQUEST_INSTALL_PACKAGES,
            },
        )
    if flavor == "canary":
        return (
            {
                PERMISSION_MANAGE_EXTERNAL_STORAGE,
                PERMISSION_ANDROID_AUTO,
                PERMISSION_REQUEST_INSTALL_PACKAGES,
            },
            set(),
        )
    raise VerificationError(f"unknown flavor: {flavor}")


def check_elf_alignment(data: bytes) -> tuple[bool, str]:
    """Check that every ELF PT_LOAD segment is aligned for 16 KB pages."""
    if len(data) < 52 or data[:4] != b"\x7fELF":
        return False, "not an ELF file"
    elf_class = data[4]
    elf_data = data[5]
    if elf_data == 1:
        endian = "<"
    elif elf_data == 2:
        endian = ">"
    else:
        return False, f"unsupported ELF endianness {elf_data}"

    if elf_class == 2:
        if len(data) < 64:
            return False, "truncated ELF64 header"
        phoff = struct.unpack_from(endian + "Q", data, 32)[0]
        phentsize = struct.unpack_from(endian + "H", data, 54)[0]
        phnum = struct.unpack_from(endian + "H", data, 56)[0]
        min_header = 56
        align_offset = 48
        align_format = "Q"
    elif elf_class == 1:
        phoff = struct.unpack_from(endian + "I", data, 28)[0]
        phentsize = struct.unpack_from(endian + "H", data, 42)[0]
        phnum = struct.unpack_from(endian + "H", data, 44)[0]
        min_header = 32
        align_offset = 28
        align_format = "I"
    else:
        return False, f"unsupported ELF class {elf_class}"

    if phentsize < min_header:
        return False, f"invalid program header entry size {phentsize}"
    if phnum == 0:
        return False, "ELF has no program headers"
    if phoff + phentsize * phnum > len(data):
        return False, "truncated ELF program header table"

    alignments: list[int] = []
    for index in range(phnum):
        entry = phoff + index * phentsize
        p_type = struct.unpack_from(endian + "I", data, entry)[0]
        if p_type != 1:  # PT_LOAD
            continue
        align = struct.unpack_from(endian + align_format, data, entry + align_offset)[0]
        alignments.append(align)
    if not alignments:
        return False, "ELF has no PT_LOAD segments"
    minimum = min(alignments)
    if minimum < SIXTEEN_KB:
        return False, f"min PT_LOAD p_align=0x{minimum:x} (< 0x4000)"
    return True, f"min PT_LOAD p_align=0x{minimum:x}"


def _check(name: str, passed: bool, detail: str = "") -> dict[str, Any]:
    return {"name": name, "status": "PASS" if passed else "FAIL", "detail": detail}


def _status(checks: Sequence[Mapping[str, Any]]) -> str:
    return "PASS" if all(check["status"] == "PASS" for check in checks) else "FAIL"


def verify_artifact(
    artifact_path: Path,
    spec: Mapping[str, Any],
    toolchain: Toolchain,
    runner: CommandRunner,
) -> dict[str, Any]:
    """Inspect one APK/AAB and return its check results and metadata."""
    checks: list[dict[str, Any]] = []
    metadata: dict[str, Any] = {
        "package": None,
        "version_code": None,
        "version_name": None,
        "permissions": [],
        "label": None,
        "min_sdk": None,
        "abis": [],
        "signer_sha256": None,
    }
    result_base = {
        "id": spec.get("id"),
        "path": spec.get("path"),
        "kind": spec.get("kind"),
        "flavor": spec.get("flavor"),
        "distribution": spec.get("distribution"),
        "sha256": None,
        "size_bytes": None,
        "metadata": metadata,
        "checks": checks,
        "status": "FAIL",
    }

    if not artifact_path.is_file():
        checks.append(_check("file exists", False, f"missing: {artifact_path}"))
        return result_base

    size_bytes = artifact_path.stat().st_size
    digest = sha256_file(artifact_path)
    result_base["sha256"] = digest
    result_base["size_bytes"] = size_bytes
    checks.append(_check("file exists", size_bytes > 0, f"{size_bytes} bytes"))

    kind = str(spec.get("kind") or artifact_path.suffix.lstrip(".")).lower()
    expected_abis = sorted(str(abi) for abi in spec.get("expected_abis", []))
    expect_discord = bool(spec.get("expect_discord", True))

    entries: list[str] = []
    try:
        with zipfile.ZipFile(artifact_path) as archive:
            bad_entry = archive.testzip()
            checks.append(
                _check(
                    "ZIP integrity",
                    bad_entry is None,
                    "ok" if bad_entry is None else f"corrupt entry: {bad_entry}",
                )
            )
            entries = [info.filename for info in archive.infolist() if not info.is_dir()]

            if kind == "aab":
                abi_re = re.compile(r"^base/lib/([^/]+)/[^/]+$")
                dex_re = re.compile(r"^base/dex/classes\d*\.dex$")
            else:
                abi_re = re.compile(r"^lib/([^/]+)/[^/]+$")
                dex_re = re.compile(r"^classes\d*\.dex$")
            abis = sorted(
                {
                    match.group(1)
                    for entry in entries
                    if (match := abi_re.match(entry))
                }
            )
            metadata["abis"] = abis
            abi_ok = abis == expected_abis
            checks.append(
                _check(
                    "packaged ABIs",
                    abi_ok,
                    f"expected {expected_abis}, found {abis}",
                )
            )
            dex_ok = any(dex_re.match(entry) for entry in entries)
            checks.append(
                _check("DEX bytecode", dex_ok, "classes*.dex present" if dex_ok else "no classes*.dex")
            )

            lib_entries = set(entries)
            missing_libs: list[str] = []
            for abi in expected_abis:
                prefix = "base/lib" if kind == "aab" else "lib"
                for library in REQUIRED_NATIVE_LIBS:
                    if f"{prefix}/{abi}/{library}" not in lib_entries:
                        missing_libs.append(f"{abi}/{library}")
                partner = f"{prefix}/{abi}/{DISCORD_SDK_LIB}"
                if expect_discord:
                    if partner not in lib_entries:
                        missing_libs.append(f"{abi}/{DISCORD_SDK_LIB}")
                elif partner in lib_entries:
                    missing_libs.append(f"unexpected {abi}/{DISCORD_SDK_LIB}")
            checks.append(
                _check(
                    "native libraries & Discord packaging",
                    not missing_libs,
                    "ok" if not missing_libs else ", ".join(missing_libs[:8]),
                )
            )

            alignment_failures: list[str] = []
            prefix = "base/lib" if kind == "aab" else "lib"
            for abi in expected_abis:
                if abi not in SIXTEEN_KB_ABIS:
                    continue
                for entry in entries:
                    if not entry.startswith(f"{prefix}/{abi}/") or not entry.endswith(".so"):
                        continue
                    data = archive.read(entry)
                    aligned, detail = check_elf_alignment(data)
                    if not aligned:
                        alignment_failures.append(f"{entry}: {detail}")
            checks.append(
                _check(
                    "16 KB ELF alignment",
                    not alignment_failures,
                    "ok" if not alignment_failures else "; ".join(alignment_failures[:5]),
                )
            )
    except (zipfile.BadZipFile, OSError, EOFError) as exc:
        checks.append(_check("ZIP integrity", False, str(exc)))
        result_base["status"] = _status(checks)
        return result_base

    manifest: dict[str, Any] | None = None
    try:
        if kind == "aab":
            manifest = inspect_manifest_aab(artifact_path, toolchain, runner)
        else:
            manifest = inspect_manifest_apk(artifact_path, toolchain, runner)
        metadata.update(manifest)
    except VerificationError as exc:
        checks.append(_check("manifest readable", False, str(exc)))

    if manifest is not None:
        expected_package = spec.get("expected_package")
        checks.append(
            _check(
                "package",
                expected_package is None or manifest["package"] == expected_package,
                f"expected {expected_package}, found {manifest['package']}",
            )
        )
        expected_version_name = spec.get(
            "expected_version_name", spec.get("release_version")
        )
        checks.append(
            _check(
                "versionName",
                expected_version_name is None
                or manifest["version_name"] == expected_version_name,
                f"expected {expected_version_name}, found {manifest['version_name']}",
            )
        )
        expected_version_code = spec.get(
            "expected_version_code", spec.get("release_version_code")
        )
        checks.append(
            _check(
                "versionCode",
                expected_version_code is None
                or manifest["version_code"] == int(expected_version_code),
                f"expected {expected_version_code}, found {manifest['version_code']}",
            )
        )

        required, forbidden = permission_expectations(str(spec.get("flavor", "")))
        actual_permissions = set(manifest["permissions"])
        missing_permissions = sorted(required - actual_permissions)
        forbidden_present = sorted(forbidden & actual_permissions)
        permission_ok = not missing_permissions and not forbidden_present
        permission_detail = "ok"
        if missing_permissions:
            permission_detail = "missing: " + ", ".join(missing_permissions)
        if forbidden_present:
            permission_detail += (
                "; " if not permission_ok or missing_permissions else ""
            ) + "forbidden: " + ", ".join(forbidden_present)
        checks.append(_check("distribution permissions", permission_ok, permission_detail))

        expected_label = spec.get("expected_label")
        if manifest.get("label") is not None and expected_label is not None:
            checks.append(
                _check(
                    "application label",
                    manifest["label"] == expected_label,
                    f"expected {expected_label}, found {manifest['label']}",
                )
            )

    try:
        signer_sha = verify_signature(artifact_path, kind, toolchain, runner)
        metadata["signer_sha256"] = signer_sha
        expected_signer = spec.get("expected_signer_sha256")
        checks.append(
            _check(
                "release signature",
                True,
                f"signer SHA-256 {signer_sha}",
            )
        )
        if expected_signer:
            checks.append(
                _check(
                    "signing certificate matches expected key",
                    normalize_sha256(str(expected_signer)) == signer_sha,
                    f"expected {str(expected_signer).lower()}, found {signer_sha}",
                )
            )
    except VerificationError as exc:
        checks.append(_check("release signature", False, str(exc)))

    result_base["status"] = _status(checks)
    return result_base


def parse_checksum_file(path: Path) -> dict[str, str]:
    """Parse a SHA256SUMS-style file and reject malformed/duplicate entries."""
    if not path.is_file():
        raise VerificationError(f"checksum file not found: {path}")
    entries: dict[str, str] = {}
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line:
            continue
        match = CHECKSUM_LINE_RE.match(line)
        if not match:
            raise VerificationError(f"invalid checksum line in {path}: {raw_line!r}")
        digest = match.group(1).lower()
        name = match.group(2)
        if name in entries:
            raise VerificationError(f"duplicate checksum entry in {path}: {name}")
        entries[name] = digest
    return entries


def expected_github_names(version: str) -> tuple[str, str]:
    return (
        f"flick_{version}-official-arm64-v8a.apk",
        f"flick_{version}-official-full-universal.apk",
    )


def _checksum_consistency_check(
    name: str,
    checksum_path: Path,
    expected: Mapping[str, str],
    required: bool,
) -> dict[str, Any]:
    if not required and not checksum_path.exists():
        return _check(name, True, "not required for this build scope")
    try:
        actual = parse_checksum_file(checksum_path)
    except VerificationError as exc:
        return _check(name, False, str(exc))
    if actual == dict(expected):
        return _check(name, True, f"{len(actual)} entries match")
    missing = sorted(set(expected) - set(actual))
    extra = sorted(set(actual) - set(expected))
    mismatched = sorted(
        key for key in set(actual) & set(expected) if actual[key] != expected[key]
    )
    details: list[str] = []
    if missing:
        details.append("missing: " + ", ".join(missing))
    if extra:
        details.append("extra: " + ", ".join(extra))
    if mismatched:
        details.append("hash mismatch: " + ", ".join(mismatched))
    return _check(name, False, "; ".join(details) or "checksum mismatch")


def verify_release_directory(
    release_dir: Path,
    runner: CommandRunner | None = None,
    toolchain: Toolchain | None = None,
    env: Mapping[str, str] | None = None,
    generated_at: str | None = None,
) -> dict[str, Any]:
    """Verify a staged release directory using its build manifest."""
    release_path = Path(release_dir)
    manifest_path = release_path / "reports" / "build-manifest.json"
    if not manifest_path.is_file():
        raise VerificationError(f"build manifest not found: {manifest_path}")
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise VerificationError(f"cannot read build manifest {manifest_path}: {exc}") from exc

    release = manifest.get("release", {})
    version = release.get("version")
    version_code = release.get("version_code")
    if not version or version_code is None:
        raise VerificationError("build manifest is missing release.version/version_code")

    runner = runner or CommandRunner()
    if toolchain is None:
        repo_root = Path(manifest.get("repo_root") or Path(__file__).resolve().parents[1])
        toolchain = discover_toolchain(repo_root, env)

    global_checks: list[dict[str, Any]] = []
    global_checks.append(
        _check(
            "toolchain",
            not toolchain.issues,
            "ok" if not toolchain.issues else "; ".join(toolchain.issues),
        )
    )

    artifacts: list[dict[str, Any]] = []
    for entry in manifest.get("artifacts", []):
        spec = dict(entry)
        spec.setdefault("expected_version_name", version)
        spec.setdefault("expected_version_code", version_code)
        artifact_path = release_path / str(spec.get("path", ""))
        artifacts.append(verify_artifact(artifact_path, spec, toolchain, runner))

    github_artifacts = [
        (spec, verified)
        for spec, verified in zip(manifest.get("artifacts", []), artifacts)
        if spec.get("distribution") == "github"
    ]
    distribution_artifacts = [
        (spec, verified)
        for spec, verified in zip(manifest.get("artifacts", []), artifacts)
        if spec.get("distribution") in ("github", "play")
    ]

    if github_artifacts:
        required_names = expected_github_names(str(version))
        actual_names = [Path(str(spec.get("path"))).name for spec, _ in github_artifacts]
        name_ok = sorted(actual_names) == sorted(required_names)
        arm64_ok = required_names[0] in actual_names and all(
            "full" not in name.lower()
            for name in actual_names
            if name == required_names[0]
        )
        universal_ok = required_names[1] in actual_names and all(
            "full" in name.lower() and "universal" in name.lower()
            for name in actual_names
            if name == required_names[1]
        )
        global_checks.append(
            _check(
                "updater-compatible GitHub filenames",
                name_ok and arm64_ok and universal_ok,
                f"found {actual_names}; expected {list(required_names)}",
            )
        )

        public_expected = {
            Path(str(spec.get("path"))).name: verified.get("sha256")
            for spec, verified in github_artifacts
            if verified.get("sha256")
        }
        global_checks.append(
            _checksum_consistency_check(
                "public GitHub SHA256SUMS",
                release_path / "github" / "SHA256SUMS",
                public_expected,
                required=True,
            )
        )

    private_expected = {
        Path(str(spec.get("path"))).as_posix(): verified.get("sha256")
        for spec, verified in distribution_artifacts
        if verified.get("sha256")
    }
    global_checks.append(
        _checksum_consistency_check(
            "private release checksums",
            release_path / "reports" / "checksums.sha256",
            private_expected,
            required=bool(distribution_artifacts),
        )
    )

    artifact_failures = sum(
        1 for artifact in artifacts if artifact["status"] != "PASS"
    )
    global_failures = sum(
        1 for check in global_checks if check["status"] != "PASS"
    )
    all_checks = global_checks + [
        check for artifact in artifacts for check in artifact["checks"]
    ]
    passed = sum(1 for check in all_checks if check["status"] == "PASS")
    failed = len(all_checks) - passed

    return {
        "schema_version": SCHEMA_VERSION,
        "generated_at": generated_at
        or datetime.now(timezone.utc).replace(microsecond=0).isoformat(),
        "release_version": version,
        "release_version_code": version_code,
        "status": "PASS"
        if artifact_failures == 0 and global_failures == 0
        else "FAIL",
        "global_checks": global_checks,
        "artifacts": artifacts,
        "summary": {
            "artifacts": len(artifacts),
            "artifacts_failed": artifact_failures,
            "global_checks_failed": global_failures,
            "checks_passed": passed,
            "checks_failed": failed,
        },
    }


def format_verification_text(report: Mapping[str, Any]) -> str:
    lines = [
        "Flick release verification",
        f"Release: {report['release_version']} ({report['release_version_code']})",
        "",
        "Global checks:",
    ]
    for check in report["global_checks"]:
        lines.append(f"  [{check['status']}] {check['name']}: {check['detail']}")
    lines.append("")
    lines.append("Artifacts:")
    for artifact in report["artifacts"]:
        metadata = artifact.get("metadata", {})
        lines.append(
            f"  [{artifact['status']}] {artifact['path']} "
            f"(package={metadata.get('package')}, "
            f"version={metadata.get('version_name')}/{metadata.get('version_code')}, "
            f"abis={','.join(metadata.get('abis') or [])})"
        )
        for check in artifact["checks"]:
            if check["status"] != "PASS":
                lines.append(f"    [{check['status']}] {check['name']}: {check['detail']}")
    summary = report["summary"]
    lines.append("")
    lines.append(
        f"Checks: {summary['checks_passed']} passed, {summary['checks_failed']} failed"
    )
    lines.append(f"Status: {report['status']}")
    return "\n".join(lines)


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Verify a staged Flick release directory."
    )
    parser.add_argument(
        "release_dir",
        type=Path,
        help="Release staging directory containing reports/build-manifest.json",
    )
    parser.add_argument(
        "--format",
        choices=("human", "json"),
        default="human",
        help="Output format (default: human)",
    )
    args = parser.parse_args(argv)

    try:
        report = verify_release_directory(args.release_dir)
    except VerificationError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2

    if args.format == "json":
        print(json.dumps(report, indent=2, sort_keys=True))
    else:
        print(format_verification_text(report))
    return 0 if report["status"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())

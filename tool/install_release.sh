#!/usr/bin/env bash
# Build, validate, and install a Flick release APK without ever uninstalling.
#
# Usage: tool/install_release.sh <device-serial> [flavor]
# Flavor defaults to "full". Installation uses `adb install -r` only; any
# validation or install failure stops and preserves diagnostics for inspection.
set -Eeuo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 <device-serial> [full|play|canary]" >&2
  exit 2
fi

serial="$1"
flavor="${2:-full}"
case "$flavor" in
  full|play) expected_package="com.mossapps.flick" ;;
  canary) expected_package="com.mossapps.flick.canary" ;;
  *)
    echo "Unsupported flavor: $flavor (expected full, play, or canary)" >&2
    exit 2
    ;;
esac

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
apk="$root/build/app/outputs/flutter-apk/app-${flavor}-release.apk"
log_dir="$root/build/install-diagnostics"
diagnostics=()

preserve_failure() {
  local message="$1"
  local stamp
  stamp="$(date -u +%Y%m%dT%H%M%SZ)"
  mkdir -p "$log_dir"
  local log="$log_dir/install-${stamp}.log"
  {
    echo "message=$message"
    echo "serial=$serial"
    echo "flavor=$flavor"
    echo "apk=$apk"
    printf '%s\n' "${diagnostics[@]}"
    if [[ -f "$apk" ]]; then
      echo "apkBytes=$(wc -c < "$apk" | tr -d ' ')"
      sha256sum "$apk"
    else
      echo "apkMissing"
    fi
  } > "$log"
  if [[ -f "$apk" ]]; then
    cp -p "$apk" "$log_dir/failed-${stamp}-${flavor}.apk" || true
  fi
  echo "install_release: $message" >&2
  echo "Diagnostics: $log" >&2
  exit 1
}

find_sdk_tool() {
  local name="$1"
  local sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
  if [[ -d "$sdk/build-tools" ]]; then
    find "$sdk/build-tools" -maxdepth 2 -type f -name "$name" 2>/dev/null |
      sort -V | tail -n 1
  fi
}

echo "Building $flavor release (arm64-v8a)…"
if ! flutter build apk --release --flavor "$flavor" \
  --target-platform android-arm64; then
  preserve_failure "Flutter build failed; no installation was attempted."
fi
if [[ ! -s "$apk" ]]; then
  preserve_failure "Expected APK was not produced; no installation was attempted."
fi

if ! command -v unzip >/dev/null 2>&1; then
  preserve_failure "unzip is required to validate the APK."
fi

if ! unzip -tq "$apk" >/dev/null 2>&1; then
  diagnostics+=("unzip=integrity_failed")
  preserve_failure "APK failed ZIP integrity validation; no installation was attempted."
fi

entries="$(unzip -Z1 "$apk")"
for entry in \
  AndroidManifest.xml \
  lib/arm64-v8a/libapp.so \
  lib/arm64-v8a/libflutter.so \
  lib/arm64-v8a/librust_lib_flick_player.so; do
  if ! grep -Fxq "$entry" <<< "$entries"; then
    diagnostics+=("missingEntry=$entry")
    preserve_failure "APK is missing required entry $entry; no installation was attempted."
  fi
done
if ! grep -Eq '^classes[0-9]*\.dex$' <<< "$entries"; then
  diagnostics+=("missingEntry=classes*.dex")
  preserve_failure "APK contains no DEX bytecode; no installation was attempted."
fi

apksigner_bin="${FLICK_APKSIGNER:-}"
if [[ -z "$apksigner_bin" ]]; then
  apksigner_bin="$(command -v apksigner 2>/dev/null || true)"
fi
if [[ -z "$apksigner_bin" ]]; then
  apksigner_bin="$(find_sdk_tool apksigner || true)"
fi
if [[ -z "$apksigner_bin" || ! -x "$apksigner_bin" ]]; then
  preserve_failure "apksigner was not found; refusing to install an unverified APK."
fi
if ! "$apksigner_bin" verify "$apk" >/dev/null 2>&1; then
  diagnostics+=("apksigner=verify_failed")
  preserve_failure "APK signature verification failed; no installation was attempted."
fi

aapt_bin="${FLICK_AAPT:-}"
if [[ -z "$aapt_bin" ]]; then
  aapt_bin="$(command -v aapt 2>/dev/null || true)"
fi
if [[ -z "$aapt_bin" ]]; then
  aapt_bin="$(find_sdk_tool aapt || true)"
fi
if [[ -z "$aapt_bin" || ! -x "$aapt_bin" ]]; then
  preserve_failure "aapt was not found; cannot verify APK package identity."
fi
if ! badging="$("$aapt_bin" dump badging "$apk" 2>&1)"; then
  diagnostics+=("aapt=badging_failed")
  preserve_failure "Could not read APK package metadata; no installation was attempted."
fi
package_name="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<< "$badging" | head -n 1)"
version_code="$(sed -n "s/^package: .*versionCode='\([0-9][0-9]*\)'.*/\1/p" <<< "$badging" | head -n 1)"
version_name="$(sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p" <<< "$badging" | head -n 1)"
if [[ "$package_name" != "$expected_package" ]]; then
  diagnostics+=("package=${package_name:-unreadable}")
  preserve_failure "APK package is not $expected_package; no installation was attempted."
fi
if [[ ! "$version_code" =~ ^[0-9]+$ ]]; then
  preserve_failure "APK versionCode is unreadable; no installation was attempted."
fi
diagnostics+=("package=$package_name" "versionCode=$version_code" "versionName=${version_name:-unknown}")

adb_bin="${FLICK_ADB:-adb}"
if ! command -v "$adb_bin" >/dev/null 2>&1; then
  preserve_failure "adb was not found; no installation was attempted."
fi
state="$("$adb_bin" -s "$serial" get-state 2>&1 || true)"
if [[ "$state" != "device" ]]; then
  diagnostics+=("adbState=$state")
  preserve_failure "Device $serial is not available for installation."
fi

abilist="$("$adb_bin" -s "$serial" shell getprop ro.product.cpu.abilist 2>/dev/null | tr -d '\r' || true)"
if [[ -n "$abilist" && ",$abilist," != *",arm64-v8a,"* ]]; then
  diagnostics+=("abilist=$abilist")
  preserve_failure "Device $serial does not report arm64-v8a support."
fi

installed="$("$adb_bin" -s "$serial" shell dumpsys package "$expected_package" 2>/dev/null | tr -d '\r' || true)"
installed_code="$(sed -n 's/.*versionCode=\([0-9][0-9]*\).*/\1/p' <<< "$installed" | head -n 1)"
if [[ -n "$installed_code" && "$installed_code" =~ ^[0-9]+$ ]] &&
  (( 10#$version_code < 10#$installed_code )); then
  diagnostics+=("installedVersionCode=$installed_code")
  preserve_failure "Refusing to downgrade installed versionCode $installed_code to $version_code."
fi

echo "Installing $package_name $version_name ($version_code) without uninstalling…"
install_output="$(mktemp)"
trap 'rm -f "$install_output"' EXIT
if ! "$adb_bin" -s "$serial" install -r "$apk" >"$install_output" 2>&1; then
  diagnostics+=("adbInstall=failed" "$(cat "$install_output")")
  preserve_failure "adb install -r failed; the existing app and its data were not uninstalled."
fi
cat "$install_output"
if ! grep -q '^Success' "$install_output"; then
  diagnostics+=("adbInstall=missing_success" "$(cat "$install_output")")
  preserve_failure "adb did not confirm a successful install; existing app data was not cleared."
fi
echo "Installed successfully on $serial."

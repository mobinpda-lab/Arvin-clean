#!/usr/bin/env bash
set -euo pipefail

sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [[ -z "$sdk_root" || ! -d "$sdk_root" ]]; then
  echo "ANDROID_SDK_ROOT/ANDROID_HOME is missing or not a directory." >&2
  exit 1
fi

package="system-images;android-35;default;x86_64"
image_dir="$sdk_root/system-images/android-35/default/x86_64"
sdkmanager_bin="${SDKMANAGER_BIN:-$sdk_root/cmdline-tools/latest/bin/sdkmanager}"
if [[ ! -x "$sdkmanager_bin" ]]; then
  echo "Android SDK manager is unavailable: $sdkmanager_bin" >&2
  exit 1
fi

# source.properties describes the Android system image using the API, ABI,
# tag, and package revision fields. Pkg.Path is not a standard property.
valid_image() {
  local properties="$image_dir/source.properties"
  [[ -s "$image_dir/system.img" && -s "$properties" ]] &&
    grep -Fxq 'AndroidVersion.ApiLevel=35' "$properties" &&
    grep -Fxq 'SystemImage.Abi=x86_64' "$properties" &&
    grep -Fxq 'SystemImage.TagId=default' "$properties" &&
    grep -Fxq 'Pkg.Revision=2' "$properties"
}

if valid_image; then
  echo "ANDROID_EMULATOR_IMAGE=PASS package=$package api=35 abi=x86_64 tag=default revision=2 source=preinstalled"
  exit 0
fi

for attempt in 1 2 3; do
  echo "ANDROID_EMULATOR_IMAGE_INSTALL_ATTEMPT=$attempt package=$package"
  install_rc=0
  "$sdkmanager_bin" --install "$package" --channel=0 || install_rc=$?

  if valid_image; then
    echo "ANDROID_EMULATOR_IMAGE=PASS package=$package api=35 abi=x86_64 tag=default revision=2 attempt=$attempt"
    exit 0
  fi

  echo "ANDROID_EMULATOR_IMAGE_VERIFY=FAIL attempt=$attempt sdkmanager_exit=$install_rc" >&2
  # Remove only this incomplete package before retrying. Never touch other SDK
  # packages, installed NDKs, platform-tools, or the user's project data.
  rm -rf "$image_dir"
  if [[ "$attempt" -lt 3 ]]; then
    sleep "$((attempt * 10))"
  fi
done

echo "ANDROID_EMULATOR_IMAGE=FAIL package=$package expected_api=35 expected_abi=x86_64 expected_tag=default expected_revision=2 attempts=3" >&2
exit 1

#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
helper="$repo_root/.github/scripts/ensure-android-emulator-image.sh"
temp_root="$(mktemp -d)"
trap 'rm -rf "$temp_root"' EXIT

export ANDROID_SDK_ROOT="$temp_root/sdk"
export SDKMANAGER_BIN="$temp_root/fake-sdkmanager"
export SDKMANAGER_CALLS_FILE="$temp_root/sdkmanager-calls"
mkdir -p "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin"
printf '0' > "$SDKMANAGER_CALLS_FILE"

cat > "$SDKMANAGER_BIN" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
[[ "$#" -eq 3 ]]
[[ "$1" == "--install" ]]
[[ "$2" == "system-images;android-35;default;x86_64" ]]
[[ "$3" == "--channel=0" ]]
calls="$(cat "$SDKMANAGER_CALLS_FILE")"
calls=$((calls + 1))
printf '%s' "$calls" > "$SDKMANAGER_CALLS_FILE"
if [[ "$calls" -eq 1 ]]; then
  echo "Warning: Premature EOF" >&2
  exit 1
fi
image_dir="$ANDROID_SDK_ROOT/system-images/android-35/default/x86_64"
mkdir -p "$image_dir"
cat > "$image_dir/source.properties" <<'PROPERTIES'
AndroidVersion.ApiLevel=35
SystemImage.Abi=x86_64
SystemImage.TagId=default
Pkg.Revision=2
PROPERTIES
printf 'verified-image' > "$image_dir/system.img"
FAKE
chmod +x "$SDKMANAGER_BIN"

bash "$helper"
[[ "$(cat "$SDKMANAGER_CALLS_FILE")" == "2" ]]
bash "$helper"
[[ "$(cat "$SDKMANAGER_CALLS_FILE")" == "2" ]]

image_dir="$ANDROID_SDK_ROOT/system-images/android-35/default/x86_64"
# Each wrong metadata field must be rejected and repaired by sdkmanager.
sed -i 's/^AndroidVersion.ApiLevel=35$/AndroidVersion.ApiLevel=34/' "$image_dir/source.properties"
bash "$helper"
[[ "$(cat "$SDKMANAGER_CALLS_FILE")" == "3" ]]

sed -i 's/^SystemImage.Abi=x86_64$/SystemImage.Abi=arm64-v8a/' "$image_dir/source.properties"
bash "$helper"
[[ "$(cat "$SDKMANAGER_CALLS_FILE")" == "4" ]]

sed -i 's/^SystemImage.TagId=default$/SystemImage.TagId=google_apis/' "$image_dir/source.properties"
bash "$helper"
[[ "$(cat "$SDKMANAGER_CALLS_FILE")" == "5" ]]

sed -i 's/^Pkg.Revision=2$/Pkg.Revision=1/' "$image_dir/source.properties"
bash "$helper"
[[ "$(cat "$SDKMANAGER_CALLS_FILE")" == "6" ]]

grep -Fxq 'AndroidVersion.ApiLevel=35' "$image_dir/source.properties"
grep -Fxq 'SystemImage.Abi=x86_64' "$image_dir/source.properties"
grep -Fxq 'SystemImage.TagId=default' "$image_dir/source.properties"
grep -Fxq 'Pkg.Revision=2' "$image_dir/source.properties"
test -s "$image_dir/system.img"

echo "ANDROID_EMULATOR_IMAGE_METADATA_AND_RETRY_CONTRACT=PASS"

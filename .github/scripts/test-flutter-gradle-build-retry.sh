#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HELPER="$ROOT/.github/scripts/flutter-gradle-build-retry.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
cat > "$tmp/bin/flutter" <<'MOCK'
#!/usr/bin/env bash
set -Eeuo pipefail
count_file="$MOCK_FLUTTER_COUNT_FILE"
count=0
[[ -f "$count_file" ]] && count="$(cat "$count_file")"
count=$((count + 1))
printf '%s\n' "$count" > "$count_file"
case "$MOCK_FLUTTER_MODE" in
  transient_then_success)
    if ((count == 1)); then
      echo "Could not GET dependency: Received status code 429 from server: Too Many Requests" >&2
      exit 1
    fi
    echo "BUILD SUCCESSFUL"
    ;;
  permanent_failure)
    echo "Compilation failed: unresolved reference" >&2
    exit 1
    ;;
  always_transient)
    echo "Received status code 429: Too Many Requests" >&2
    exit 1
    ;;
  *)
    echo "Unknown mock mode" >&2
    exit 99
    ;;
esac
MOCK
chmod +x "$tmp/bin/flutter"
export PATH="$tmp/bin:$PATH"
export MOCK_FLUTTER_COUNT_FILE="$tmp/count"
export ARVIN_GRADLE_NETWORK_RETRY_BASE_DELAY_SECONDS=0
export ARVIN_GRADLE_NETWORK_RETRY_ATTEMPTS=3
export MOCK_FLUTTER_MODE=transient_then_success
rm -f "$MOCK_FLUTTER_COUNT_FILE"
bash "$HELPER" flutter build apk
test "$(cat "$MOCK_FLUTTER_COUNT_FILE")" = 2
export MOCK_FLUTTER_MODE=permanent_failure
rm -f "$MOCK_FLUTTER_COUNT_FILE"
if bash "$HELPER" flutter build apk; then
  echo "TEST_FAILURE=permanent compiler error unexpectedly passed" >&2
  exit 1
fi
test "$(cat "$MOCK_FLUTTER_COUNT_FILE")" = 1
export MOCK_FLUTTER_MODE=always_transient
rm -f "$MOCK_FLUTTER_COUNT_FILE"
if bash "$HELPER" flutter build apk; then
  echo "TEST_FAILURE=exhausted transient retries unexpectedly passed" >&2
  exit 1
fi
test "$(cat "$MOCK_FLUTTER_COUNT_FILE")" = 3
echo "FLUTTER_GRADLE_BUILD_RETRY_CONTRACT=PASS"

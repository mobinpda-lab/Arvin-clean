#!/usr/bin/env bash
# Retry only the known transient GitHub release-asset signed-URL expiry.
# All other test failures remain failures; SQLite's package SHA-256 check stays enabled.
set -euo pipefail

if [[ $# -eq 0 ]]; then
  echo "usage: run_flutter_test_with_retry.sh <command> [args...]" >&2
  exit 64
fi

max_attempts="${ARVIN_SQLITE_ASSET_RETRY_ATTEMPTS:-3}"
if ! [[ "$max_attempts" =~ ^[1-5]$ ]]; then
  echo "ARVIN_SQLITE_ASSET_RETRY_ATTEMPTS must be between 1 and 5" >&2
  exit 64
fi

for ((attempt = 1; attempt <= max_attempts; attempt++)); do
  log_file="$(mktemp)"
  set +e
  "$@" 2>&1 | tee "$log_file"
  command_status="${PIPESTATUS[0]}"
  set -e

  if [[ "$command_status" -eq 0 ]]; then
    rm -f "$log_file"
    exit 0
  fi

  if grep -Fq 'Unexpected response code: 618 jwt:expired' "$log_file" &&
     [[ "$attempt" -lt "$max_attempts" ]]; then
    echo "SQLITE_NATIVE_ASSET_RETRY=$attempt reason=github_release_asset_jwt_expired"
    # Remove only generated sqlite3 hook download artifacts so the next attempt
    # obtains a fresh release-asset redirect. Never touch Pub cache or user data.
    if [[ -d .dart_tool/hooks_runner/shared/sqlite3/build ]]; then
      find .dart_tool/hooks_runner/shared/sqlite3/build -mindepth 1 -maxdepth 1 \
        -type d -name 'download-*' -exec rm -rf -- {} +
    fi
    rm -f "$log_file"
    sleep "$((attempt * 5))"
    continue
  fi

  rm -f "$log_file"
  exit "$command_status"
done

exit 1

#!/usr/bin/env bash
# Retry only transient Gradle repository/network failures; never retry source or compiler failures.
set -Eeuo pipefail
if (($# == 0)); then
  echo "USAGE: flutter-gradle-build-retry.sh <command> [args...]" >&2
  exit 64
fi
max_attempts="${ARVIN_GRADLE_NETWORK_RETRY_ATTEMPTS:-3}"
base_delay="${ARVIN_GRADLE_NETWORK_RETRY_BASE_DELAY_SECONDS:-30}"
if [[ ! "$max_attempts" =~ ^[1-9][0-9]*$ || ! "$base_delay" =~ ^[0-9]+$ ]]; then
  echo "GRADLE_RETRY_CONFIGURATION=INVALID" >&2
  exit 64
fi
log_file="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/arvin-gradle-build-retry-${BASHPID}.log"
for ((attempt=1; attempt<=max_attempts; attempt++)); do
  : > "$log_file"
  echo "GRADLE_BUILD_ATTEMPT=$attempt/$max_attempts"
  set +e
  "$@" 2>&1 | tee "$log_file"
  command_status="${PIPESTATUS[0]}"
  set -e
  if ((command_status == 0)); then
    echo "GRADLE_BUILD_RESULT=PASS attempt=$attempt"
    exit 0
  fi
  if ! grep -Eiq 'Received status code 429|Too Many Requests|status code 5[0-9][0-9]|HTTP 5[0-9][0-9]|Connection reset|Read timed out|SocketTimeoutException|Connect timed out' "$log_file"; then
    echo "GRADLE_BUILD_RETRY=NOT_APPLICABLE reason=non_transient_failure exit_code=$command_status"
    exit "$command_status"
  fi
  if ((attempt == max_attempts)); then
    echo "GRADLE_BUILD_RESULT=FAILURE reason=transient_repository_failure attempts=$attempt"
    exit "$command_status"
  fi
  delay=$((base_delay * attempt))
  echo "GRADLE_BUILD_RETRY=TRANSIENT_NETWORK_FAILURE delay_seconds=$delay"
  sleep "$delay"
done

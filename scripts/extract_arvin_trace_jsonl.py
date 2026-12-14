#!/usr/bin/env python3
"""Strictly extract Arvin JSONL trace records from Flutter test console output."""

from __future__ import annotations

import json
import pathlib
import re
import sys
from typing import Any

MARKER = "[ARVIN_TRACE_JSONL] "
ANSI_ESCAPE = re.compile(r"\\x1b\\[[0-?]*[ -/]*[@-~]")


class TraceExtractionError(RuntimeError):
    pass


def _write_failure(
    output_path: pathlib.Path,
    line_number: int,
    original_line: str,
    clean_line: str,
    reason: str,
    lines: list[str],
) -> None:
    diagnostic_path = output_path.with_name(
        f"{output_path.stem}-extract-failure.json"
    )
    diagnostic = {
        "line_number": line_number,
        "reason": reason,
        "original_line": original_line,
        "clean_line": clean_line,
        "context_before": lines[max(0, line_number - 4):line_number - 1],
        "context_after": lines[line_number:min(len(lines), line_number + 3)],
    }
    diagnostic_path.parent.mkdir(parents=True, exist_ok=True)
    diagnostic_path.write_text(
        json.dumps(diagnostic, ensure_ascii=False, indent=2) + "\\n",
        encoding="utf-8",
    )


def extract_trace_jsonl(
    log_path: pathlib.Path,
    output_path: pathlib.Path,
    expected_mission: str | None = None,
) -> int:
    lines = log_path.read_text(encoding="utf-8", errors="replace").splitlines()
    records: list[str] = []

    for line_number, original_line in enumerate(lines, 1):
        clean_line = ANSI_ESCAPE.sub("", original_line)
        marker_index = clean_line.find(MARKER)
        if marker_index < 0:
            continue

        raw = clean_line[marker_index + len(MARKER):].strip()
        try:
            record: Any = json.loads(raw)
        except json.JSONDecodeError as exc:
            _write_failure(
                output_path, line_number, original_line, clean_line,
                f"malformed JSON: {exc}", lines,
            )
            raise TraceExtractionError(
                f"TRACE_JSONL_EXTRACT=FAIL malformed record at {log_path}:{line_number}"
            ) from exc

        reason: str | None = None
        if not isinstance(record, dict) or record.get("event") not in {"START", "END", "ERROR"}:
            reason = "invalid event record"
        elif record.get("event_type", record.get("event")) != record.get("event"):
            reason = "event_type mismatch"
        elif expected_mission and record.get("mission_id") != expected_mission:
            reason = "mission mismatch"
        elif record.get("exception_message") not in (None, ""):
            reason = "exception text is not permitted"

        if reason is not None:
            _write_failure(
                output_path, line_number, original_line, clean_line, reason, lines,
            )
            raise TraceExtractionError(
                f"TRACE_JSONL_EXTRACT=FAIL {reason} at {log_path}:{line_number}"
            )

        records.append(raw)

    if records:
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_text("\\n".join(records) + "\\n", encoding="utf-8")

    print(f"TRACE_JSONL_EXTRACTED={len(records)} source={log_path.name}")
    return len(records)


def main(argv: list[str]) -> int:
    if len(argv) != 4:
        print(
            "usage: extract_arvin_trace_jsonl.py LOG_PATH OUTPUT_PATH EXPECTED_MISSION",
            file=sys.stderr,
        )
        return 2
    try:
        extract_trace_jsonl(
            pathlib.Path(argv[1]),
            pathlib.Path(argv[2]),
            argv[3] or None,
        )
    except TraceExtractionError as exc:
        print(str(exc), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))

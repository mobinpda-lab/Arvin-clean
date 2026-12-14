import json
import tempfile
import unittest
from pathlib import Path

from scripts.extract_arvin_trace_jsonl import (
    TraceExtractionError,
    extract_trace_jsonl,
)


class TraceJsonlExtractorTests(unittest.TestCase):
    def _record(self):
        return {
            "mission_id": "178-R",
            "event": "START",
            "event_type": "START",
            "operation_id": "operation-1",
            "exception_message": None,
        }

    def test_strips_terminal_ansi_before_strict_json_parse(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            log = root / "flutter.log"
            output = root / "trace.jsonl"
            raw = json.dumps(self._record(), separators=(",", ":"))
            log.write_text(
                f"Shell: {chr(27)}[36m[ARVIN_TRACE_JSONL] {raw}{chr(27)}[0m\n",
                encoding="utf-8",
            )

            self.assertEqual(extract_trace_jsonl(log, output, "178-R"), 1)
            self.assertEqual(json.loads(output.read_text(encoding="utf-8")), self._record())

    def test_malformed_record_fails_and_preserves_diagnostic_context(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            log = root / "flutter.log"
            output = root / "trace.jsonl"
            log.write_text(
                "before\n[ARVIN_TRACE_JSONL] {not-json}\nafter\n",
                encoding="utf-8",
            )

            with self.assertRaises(TraceExtractionError):
                extract_trace_jsonl(log, output, "178-R")

            diagnostic = root / "trace-extract-failure.json"
            self.assertTrue(diagnostic.exists())
            data = json.loads(diagnostic.read_text(encoding="utf-8"))
            self.assertEqual(data["line_number"], 2)
            self.assertIn("{not-json}", data["original_line"])
            self.assertEqual(data["context_before"], ["before"])
            self.assertEqual(data["context_after"], ["after"])


if __name__ == "__main__":
    unittest.main()

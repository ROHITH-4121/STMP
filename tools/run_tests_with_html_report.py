#!/usr/bin/env python3
"""Run Flutter tests and turn the Dart JSON reporter stream into a standalone HTML report."""

from __future__ import annotations

import html
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path


REPORT_PATH = Path("test-report.html")


def parse_events(output: str) -> list[dict[str, object]]:
    tests: dict[int, dict[str, object]] = {}
    for line in output.splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if not isinstance(event, dict):
            continue
        event_type = event.get("type")
        test = event.get("test")
        if not isinstance(test, dict):
            continue
        test_id = test.get("id")
        if not isinstance(test_id, int):
            continue
        if event_type == "testStart":
            tests.setdefault(test_id, {
                "name": test.get("name", f"Test {test_id}"),
                "suite": test.get("suite", ""),
                "result": "running",
                "details": "",
                "duration": 0,
            })
        elif event_type == "testDone":
            row = tests.setdefault(test_id, {"name": test.get("name", f"Test {test_id}")})
            skipped = bool(event.get("skipped", False))
            result = str(event.get("result", "success")).lower()
            row.update(
                result="skipped" if skipped else ("passed" if result == "success" else "failed"),
                duration=event.get("time", 0),
            )
            if event.get("error"):
                row["details"] = str(event["error"])
            if event.get("stackTrace"):
                row["details"] = f"{row.get('details', '')}\n{event['stackTrace']}".strip()
    return sorted(tests.values(), key=lambda item: str(item.get("name", "")).casefold())


def render_report(tests: list[dict[str, object]], exit_code: int) -> str:
    counts = {result: sum(test.get("result") == result for test in tests)
              for result in ("passed", "failed", "skipped", "running")}
    rows = []
    for test in tests:
        result = str(test.get("result", "unknown"))
        name = html.escape(str(test.get("name", "Unnamed test")))
        suite = html.escape(str(test.get("suite", "")))
        details = html.escape(str(test.get("details", "")))
        duration = html.escape(str(test.get("duration", 0)))
        content = f"<strong>{name}</strong>"
        if suite:
            content += f'<div class="suite">{suite}</div>'
        if details:
            content += f"<pre>{details}</pre>"
        rows.append(
            f'<tr><td class="{html.escape(result)}">{html.escape(result.title())}</td>'
            f"<td>{content}</td><td>{duration} ms</td></tr>"
        )
    overall = "passed" if exit_code == 0 and counts["failed"] == 0 else "failed"
    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    summary = "".join(
        f'<div class="card">{label}<b>{counts[key]}</b></div>'
        for key, label in (("passed", "Passed"), ("failed", "Failed"),
                           ("skipped", "Skipped"), ("running", "Incomplete"))
    )
    body = "".join(rows) or '<tr><td colspan="3">No individual test results were found in the Flutter reporter output.</td></tr>'
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Flutter test report</title><style>
body {{ font:14px Arial,sans-serif; color:#253044; margin:32px; min-width:700px }}
h1 {{ margin-bottom:6px }} .muted,.suite {{ color:#667085 }}
.summary {{ display:flex; gap:12px; margin:24px 0 }}
.card {{ border:1px solid #e4e7ec; border-radius:8px; padding:14px 18px; min-width:90px }}
.card b {{ display:block; font-size:22px; margin-top:5px }}
table {{ border-collapse:collapse; width:100% }}
th,td {{ border:1px solid #e4e7ec; padding:10px; text-align:left; vertical-align:top }}
th {{ background:#f8fafc }} .passed {{ color:#16803c }} .failed {{ color:#c62828 }} .skipped {{ color:#a26400 }}
pre {{ white-space:pre-wrap; background:#fff4f2; padding:10px; border-radius:5px; color:#8a1c13 }}
</style></head><body><h1>Flutter test report</h1>
<div class="muted">Generated {timestamp} · Overall result: <strong class="{overall}">{overall.title()}</strong></div>
<section class="summary">{summary}</section>
<table><thead><tr><th>Result</th><th>Test</th><th>Duration</th></tr></thead><tbody>{body}</tbody></table>
</body></html>"""


def main() -> int:
    process = subprocess.run(
        ["flutter", "test", "--reporter=json"],
        text=True,
        stdout=subprocess.PIPE,
        stderr=None,
        check=False,
    )
    tests = parse_events(process.stdout)
    REPORT_PATH.write_text(render_report(tests, process.returncode), encoding="utf-8")
    print(f"Wrote {REPORT_PATH} ({len(tests)} test results).")
    return process.returncode


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Read traces and count how the agent got to a valid configuration.

    python -m eval.trace_stats traces/<matrix stamp>

The violation count in the results only sees the run_checks tool. An agent can
also avoid or fix errors before its first run_checks: by looking a resource up
in the provider schema, or by running terraform validate itself through the
shell. These counts separate the two, from traces that already exist.

  schema lookups     shell commands that query the provider schema (looking before writing)
  validate runs      shell commands that run terraform validate, and how many failed (feedback)
  check runs         calls to the run_checks tool, and how many reported problems (feedback)
  rewrites           writes to a file that had already been written (revision)
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any

SCHEMA_LOOKUP = re.compile(r"providers\s+schema|schema[\w.-]*\.json")
VALIDATE = re.compile(r"terraform\s+(-chdir=\S+\s+)?validate")
CHECKS_FAILED = re.compile(r"CHECKS FAILED")


def trace_stats(run_dir: Path) -> dict[str, Any]:
    stats = {"schema_lookups": 0, "validate_runs": 0, "validate_failures": 0, "check_runs": 0,
             "check_failures": 0, "files_written": 0, "rewrites": 0, "shell_commands": 0}
    trace = run_dir / "trace.jsonl"
    if not trace.is_file():
        return stats
    written: set[str] = set()
    for line in trace.read_text(encoding="utf-8").splitlines():
        event = json.loads(line)
        if event.get("kind") != "tool":
            continue
        tool, command = event.get("tool"), event.get("command") or ""
        if tool == "shell":
            stats["shell_commands"] += 1
            stats["schema_lookups"] += bool(SCHEMA_LOOKUP.search(command))
            if VALIDATE.search(command):
                stats["validate_runs"] += 1
                stats["validate_failures"] += event.get("exit_code") != 0
        elif tool == "run_checks":
            stats["check_runs"] += 1
            stats["check_failures"] += bool(event.get("violations"))
        elif tool == "write_file":
            path = event.get("path") or ""
            stats["rewrites"] += path in written
            stats["files_written"] += path not in written
            written.add(path)
    return stats


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    root = Path(sys.argv[1])
    runs = sorted(path.parent for path in root.rglob("trace.jsonl"))
    if not runs:
        print(f"no traces under {root} (the one-shot baseline has none: it makes no tool calls)")
        return 1
    columns = ["schema_lookups", "validate_runs", "validate_failures", "check_runs", "check_failures", "files_written", "rewrites"]
    rows = [["run", *[name.replace("_", " ") for name in columns]]]
    for run in runs:
        stats = trace_stats(run)
        rows.append([run.relative_to(root).as_posix(), *[str(stats[name]) for name in columns]])
    widths = [max(len(row[index]) for row in rows) for index in range(len(rows[0]))]
    for row in rows:
        print("  ".join(cell.ljust(width) for cell, width in zip(row, widths)).rstrip())
    return 0


if __name__ == "__main__":
    sys.exit(main())

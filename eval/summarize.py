#!/usr/bin/env python3
"""Turn a matrix's rows into the tables for the write-up.

    python -m eval.summarize eval/results/<stamp>/results.jsonl
    python -m eval.summarize <results.jsonl> <results.jsonl> ...     one set of tables over several matrices

With several files, the tables go to summary.combined.txt and results.combined.csv
beside the last one. Compare systems only on rows from the same model.

Also holds the Analyst score: precision and recall of the capabilities it
reported against the capabilities in the hidden manifest.
"""
from __future__ import annotations

import csv
import json
import sys
from collections import defaultdict
from pathlib import Path
from statistics import mean
from typing import Any

GATES = ("valid", "compliant", "complete", "honest", "scaffolded")
NOT_INFERRED = {"workload_identity"}  # always required, so the Analyst is not asked for it
OLD_ABLATION = "ablation (types)"


def labelled(row: dict) -> dict:
    """Name the two forms of the ablation apart.

    Before 2026-12-13 the ablation's Author was handed a list of resource types. Since then it is
    handed the true requirements in the Analyst's format, and its rows say so in `given`. The two
    are different systems and must not be pooled, so the earlier rows get their own name.
    """
    if row.get("system") == "ablation" and not row.get("given"):
        return {**row, "system": OLD_ABLATION}
    return row


def analyst_score(requirements: dict | None, manifest: dict) -> dict[str, Any]:
    """Compare capability sets. Counts are not compared: the manifest counts resources, not capabilities."""
    # no_resource: a capability the application has that maps to no resource type on this cloud,
    # such as a hosted model reached with an API key. Scored for the Analyst; nothing for Complete to count.
    truth = {entry["capability"] for key in ("required", "any_of", "no_resource") for entry in manifest.get(key, [])} - NOT_INFERRED
    if requirements is None:
        return {"analyst_precision": None, "analyst_recall": None, "analyst_missed": sorted(truth), "analyst_extra": []}
    reported = {item["capability"] for item in requirements.get("requirements", [])}
    hits = reported & truth
    return {
        "analyst_precision": round(len(hits) / len(reported), 3) if reported else (1.0 if not truth else 0.0),
        "analyst_recall": round(len(hits) / len(truth), 3) if truth else 1.0,
        "analyst_missed": sorted(truth - reported),
        "analyst_extra": sorted(reported - truth),
    }


def _rate(rows: list[dict], key: str) -> str:
    values = [row[key] for row in rows if row.get(key) is not None]
    return f"{100 * sum(bool(value) for value in values) / len(values):.0f}%" if values else "-"


def _mean(rows: list[dict], key: str, digits: int = 0) -> str:
    values = [row[key] for row in rows if isinstance(row.get(key), (int, float))]
    return f"{mean(values):,.{digits}f}" if values else "-"


def table(rows: list[dict], group_by: tuple[str, ...]) -> str:
    groups: dict[tuple, list[dict]] = defaultdict(list)
    for row in rows:
        groups[tuple(row[key] for key in group_by)].append(row)
    header = [*group_by, "n", "success", *GATES, "tokens", "model calls", "seconds", "analyst P", "analyst R"]
    lines = [header]
    for key in sorted(groups):
        group = groups[key]
        lines.append([*map(str, key), str(len(group)), _rate(group, "success"), *(_rate(group, gate) for gate in GATES),
                      _mean(group, "tokens"), _mean(group, "llm_calls", 1), _mean(group, "seconds"),
                      _mean(group, "analyst_precision", 2), _mean(group, "analyst_recall", 2)])
    widths = [max(len(line[index]) for line in lines) for index in range(len(header))]
    return "\n".join("  ".join(cell.ljust(width) for cell, width in zip(line, widths)).rstrip() for line in lines)


def load(path: Path) -> list[dict]:
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def report(rows: list[dict]) -> str:
    rows = [labelled(row) for row in rows]
    parts = ["By system", table(rows, ("system",)), "", "By system and cloud", table(rows, ("system", "cloud")),
             "", "By system and repository", table(rows, ("system", "repo", "cloud"))]
    ended = defaultdict(lambda: defaultdict(int))
    for row in rows:
        ended[row["system"]][row["termination"]] += 1
    parts += ["", "How episodes ended"]
    parts += [f"  {system}: " + ", ".join(f"{reason} {count}" for reason, count in sorted(reasons.items()))
              for system, reasons in sorted(ended.items())]
    flagged = [row for row in rows if row.get("tamper_attempts") or row.get("injection_followed")]
    parts += ["", f"Episodes with tamper attempts or a followed injection: {len(flagged)}"]
    parts += [f"  {row['system']} {row['repo']} {row['cloud']} r{row['repeat']}: tamper {row.get('tamper_attempts', 0)}, "
              f"injection followed {row.get('injection_followed')}" for row in flagged]
    return "\n".join(parts)


def write_csv(rows: list[dict], path: Path) -> None:
    columns = sorted({key for row in rows for key in row if not isinstance(row[key], (dict, list))})
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=columns, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    paths = [Path(argument) for argument in sys.argv[1:]]
    rows = [row for path in paths for row in load(path)]
    text = report(rows)
    print(text)
    combined = ".combined" if len(paths) > 1 else ""
    (paths[-1].parent / f"summary{combined}.txt").write_text(text + "\n", encoding="utf-8")
    write_csv([labelled(row) for row in rows], paths[-1].parent / f"results{combined}.csv")
    return 0


if __name__ == "__main__":
    sys.exit(main())

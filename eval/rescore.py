#!/usr/bin/env python3
"""Score a finished matrix again, with the rules as they are now.

    python -m eval.rescore eval/results/<stamp>

Use it after a rule or the scorer changes. No episode is run again: each
episode's output directory is scored afresh and its row is updated. The rows as
they were are kept in results.before-rescore.jsonl (written once, never
overwritten), and each changed row is listed.

What this cannot redo: the checks the agent saw during its episode. An episode
that ran under an old rule got that rule's feedback. Rows record the hash of
the policies they were last scored with, not the one the agent ran under; that
one is in the trace's first line.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT))
from crew.trace import tree_hash  # noqa: E402
from eval import run_matrix  # noqa: E402
from eval.summarize import GATES, load, report, write_csv  # noqa: E402


def rescore(results_dir: Path) -> int:
    results = results_dir / "results.jsonl"
    backup = results_dir / "results.before-rescore.jsonl"
    if not backup.exists():
        shutil.copyfile(results, backup)
    manifests = {(entry["id"], cloud): entry["manifest"].format(cloud=cloud)
                 for entry in run_matrix.load_corpus() for cloud in entry["clouds"]}
    policies = tree_hash(REPO_ROOT / "policies")
    rows = load(results)
    changed = 0
    for row in rows:
        label = f"{row['system']} {row['repo']} {row['cloud']} r{row['repeat']}"
        run_dir = REPO_ROOT / row["run_dir"]
        manifest = manifests.get((row["repo"], row["cloud"]))
        if not (run_dir / "out").is_dir() or manifest is None:
            print(f"  skip  {label}: {'no output directory' if manifest else 'not in the corpus'}")
            continue
        scored = run_matrix.score(run_dir, row["cloud"], (REPO_ROOT / manifest).resolve())
        before = {gate: row.get(gate) for gate in GATES}
        after = {gate: scored["gates"][gate]["pass"] for gate in GATES}
        row.update(after)
        row["success"] = bool(scored.get("success"))
        row["scored_with_policies"] = policies
        if before != after:
            changed += 1
            flips = ", ".join(f"{gate} {'pass' if before[gate] else 'fail'} -> {'pass' if after[gate] else 'fail'}"
                              for gate in GATES if before[gate] != after[gate])
            print(f"  changed  {label}: {flips}")
    results.write_text("".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
    text = report(rows)
    (results_dir / "summary.txt").write_text(text + "\n", encoding="utf-8")
    write_csv(rows, results_dir / "results.csv")
    print(f"\n{changed} of {len(rows)} rows changed. The rows as they were: {backup.name}\n")
    print(text)
    return 0


def main() -> int:
    if len(sys.argv) != 2 or not (Path(sys.argv[1]) / "results.jsonl").is_file():
        print(__doc__)
        return 2
    return rescore(Path(sys.argv[1]).resolve())


if __name__ == "__main__":
    sys.exit(main())

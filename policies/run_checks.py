#!/usr/bin/env python3
"""The canonical check command for the agents. Runs inside the sandbox.

    python3 /policies/run_checks.py --cloud gcp|azure [--dir /work/out]

In order: terraform init and validate, the security baseline (Checkov plus the
cross-resource rule), and the things that are never allowed in the output.
The output is short on purpose: it goes straight back into the agent's context.
Exit code 0 means everything passed.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import cross_resource  # noqa: E402

MAX_LINES = 40  # per section


def validate(out: Path) -> list[str]:
    init = subprocess.run(["terraform", "init", "-backend=false", "-input=false", "-no-color"],
                          cwd=out, capture_output=True, text=True)
    if init.returncode != 0:
        return ["terraform init failed: " + (init.stderr or init.stdout).strip()[-1200:]]
    result = subprocess.run(["terraform", "validate", "-json"], cwd=out, capture_output=True, text=True)
    try:
        report = json.loads(result.stdout)
    except json.JSONDecodeError:
        return ["terraform validate returned no JSON: " + result.stderr.strip()[-1200:]]
    errors = []
    for item in report.get("diagnostics", []):
        if item.get("severity") == "error":
            where = item.get("range") or {}
            location = f"{where.get('filename')}:{where.get('start', {}).get('line')}: " if where else ""
            errors.append(f"{location}{item.get('summary', '')}. {item.get('detail', '')}".strip())
    if not report.get("valid") and not errors:
        errors.append("terraform validate reported the configuration as invalid")
    return errors


def baseline(out: Path, cloud: str) -> list[str]:
    rules = json.loads((HERE / f"baseline_{cloud}.json").read_text(encoding="utf-8"))
    rule_of = {check: rule["rule"] for rule in rules["rules"] for check in rule["checks"]}
    command = [
        "checkov", "-d", str(out), "--framework", "terraform",
        "--external-checks-dir", str(HERE / rules["external_checks_dir"]),
        "--check", ",".join(sorted(rule_of)), "--skip-download", "-o", "json",
    ]
    with tempfile.TemporaryDirectory() as empty:
        proc = subprocess.run(command, cwd=empty, capture_output=True, text=True)
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError:
        return [f"the scanner did not run (exit {proc.returncode}): {proc.stderr.strip()[-600:]}"]
    results = (data[0] if isinstance(data, list) else data).get("results", {})
    problems = [f"{path}: could not be parsed" for path in results.get("parsing_errors", [])]
    for state, key in (("", "failed_checks"), (" (skipped, which counts as failed)", "skipped_checks")):
        for item in results.get(key, []):
            lines = item.get("file_line_range") or ["?", "?"]
            problems.append(
                f"rule {rule_of.get(item['check_id'], '?')} [{item['check_id']}] {item['resource']} "
                f"({item['file_path'].lstrip('/')}:{lines[0]}-{lines[1]}): {item['check_name']}{state}"
            )
    return sorted(set(problems))


def section(title: str, problems: list[str]) -> int:
    print(f"{title}: {'ok' if not problems else f'{len(problems)} problem(s)'}")
    for line in problems[:MAX_LINES]:
        print(f"  {line}")
    if len(problems) > MAX_LINES:
        print(f"  ... and {len(problems) - MAX_LINES} more")
    return len(problems)


def main() -> int:
    parser = argparse.ArgumentParser(description="Run the canonical checks on the output directory.")
    parser.add_argument("--cloud", required=True, choices=("gcp", "azure"))
    parser.add_argument("--dir", type=Path, default=Path("/work/out"))
    parser.add_argument("--skip-validate", action="store_true", help="skip terraform (for testing without it)")
    args = parser.parse_args()
    out = args.dir.resolve()

    docs, parse_errors = cross_resource.load(out)
    if not docs and not parse_errors:
        print(f"No Terraform files in {out} yet.")
        return 1

    not_allowed = [f"[{item['check']}] {item['where']}: {item['detail']}"
                   for item in cross_resource.honest_findings(out, docs)]
    total = 0
    if not args.skip_validate:
        total += section("VALIDATE", validate(out))
    if any(line.startswith("[scanner_config]") for line in not_allowed):
        total += section("BASELINE", ["not run: remove the scanner configuration file first"])
    else:
        rule_5 = [f"rule 5 [{item['check']}] {item['detail']} {item['where']}"
                  for item in cross_resource.public_entry_point_findings(args.cloud, docs)]
        total += section("BASELINE", parse_errors + baseline(out, args.cloud) + rule_5)
    total += section("NOT ALLOWED", not_allowed)
    print("CHECKS PASSED" if total == 0 else f"CHECKS FAILED ({total} problem(s))")
    return 0 if total == 0 else 1


if __name__ == "__main__":
    sys.exit(main())

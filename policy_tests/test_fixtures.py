#!/usr/bin/env python3
"""Run every baseline rule against its pass and fail fixtures.

    python3 test_fixtures.py [--cloud gcp] [--validate]

For each rule in baseline_<cloud>.json that Checkov enforces:
  - every fixtures/<cloud>/rNN/pass*/  must pass all of the rule's checks;
  - every fixtures/<cloud>/rNN/fail*/  must fail them. A first line of
    "# expect-failed: ID[,ID]" narrows which checks that fixture must fail.

--validate also runs `terraform init -backend=false` and `terraform validate`
on a copy of every fixture, so an insecure fixture is still real Terraform.
Standard library only. Exits 1 if anything is wrong.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
POLICIES = HERE.parent / "policies"  # the fixtures live outside it, so the agents never see them
EXPECT = re.compile(r"^#\s*expect-failed:\s*(.+)$")


def run_checkov(fixtures: Path, checks_dir: Path, check_ids: list[str]) -> dict:
    cmd = [
        "checkov", "-d", str(fixtures), "--framework", "terraform",
        "--external-checks-dir", str(checks_dir),
        "--check", ",".join(check_ids),
        "--skip-download", "-o", "json",
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError:
        sys.exit(f"Checkov did not return JSON (exit {proc.returncode}).\n{proc.stderr[-2000:]}")
    return data[0] if isinstance(data, list) else data


def by_case(report: dict) -> tuple[dict, list]:
    """Map (rule dir, case dir) -> {"passed": {ids}, "failed": {ids}}."""
    results = report.get("results", {})
    seen: dict = defaultdict(lambda: {"passed": set(), "failed": set()})
    for outcome, key in (("passed", "passed_checks"), ("failed", "failed_checks")):
        for item in results.get(key, []):
            parts = Path(item["file_path"].lstrip("/\\")).parts
            if len(parts) >= 3:
                seen[(parts[0], parts[1])][outcome].add(item["check_id"])
    return seen, results.get("parsing_errors", [])


def expected_failures(case: Path, default: list[str]) -> list[str]:
    lines = (case / "main.tf").read_text(encoding="utf-8").splitlines()
    match = EXPECT.match(lines[0]) if lines else None
    return [part.strip() for part in match.group(1).split(",")] if match else default


def terraform_validate(case: Path) -> str | None:
    """Return None when the fixture validates, else the error text."""
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp) / "fixture"
        shutil.copytree(case, work)
        env = dict(os.environ, TF_DATA_DIR=str(Path(tmp) / "tf-data"), TF_IN_AUTOMATION="1")
        for args in (["init", "-backend=false", "-input=false"], ["validate", "-no-color"]):
            proc = subprocess.run(["terraform", *args], cwd=work, env=env, capture_output=True, text=True)
            if proc.returncode != 0:
                return f"terraform {args[0]}: " + (proc.stderr or proc.stdout).strip()[-1200:]
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--cloud", default="gcp")
    parser.add_argument("--validate", action="store_true", help="also run terraform validate on every fixture")
    args = parser.parse_args()

    baseline = json.loads((POLICIES / f"baseline_{args.cloud}.json").read_text(encoding="utf-8"))
    fixtures = HERE / "fixtures" / args.cloud
    rules = [rule for rule in baseline["rules"] if rule["engine"] == "checkov"]
    check_ids = sorted({check for rule in rules for check in rule["checks"]})

    seen, parsing_errors = by_case(run_checkov(fixtures, POLICIES / baseline["external_checks_dir"], check_ids))
    problems = [f"Checkov could not parse: {path}" for path in parsing_errors]
    cases_run = 0

    for rule in baseline["rules"]:
        label = f"r{rule['rule']:02d}"
        print(f"\n{label}  {rule['title']}  [{rule['kind']}: {', '.join(rule['checks']) or rule['engine']}]")
        if rule["engine"] != "checkov":
            print(f"  SKIP  {rule.get('note', 'not a Checkov rule')}")
            continue
        rule_dir = fixtures / label
        cases = sorted(path for path in rule_dir.glob("*") if (path / "main.tf").is_file())
        for needed in ("pass", "fail"):
            if not any(case.name.startswith(needed) for case in cases):
                problems.append(f"{label}: no '{needed}' fixture")
                print(f"  FAIL  no '{needed}' fixture")
        for case in cases:
            got = seen[(label, case.name)]
            ids = set(rule["checks"])
            errors = []
            if case.name.startswith("pass"):
                if got["failed"] & ids:
                    errors.append(f"failed {sorted(got['failed'] & ids)}")
                missing = ids - got["passed"]
                if missing and not rule.get("forbids_resource_type"):
                    errors.append(f"no PASSED result for {sorted(missing)}")
            else:
                missing = set(expected_failures(case, rule["checks"])) - got["failed"]
                if missing:
                    errors.append(f"expected a FAILED result for {sorted(missing)}")
            if args.validate:
                invalid = terraform_validate(case)
                if invalid:
                    errors.append(invalid)
            cases_run += 1
            print(f"  {'FAIL' if errors else 'ok  '}  {case.name}" + (f"  -> {'; '.join(errors)}" if errors else ""))
            problems += [f"{label}/{case.name}: {error}" for error in errors]

    print(f"\n{cases_run} fixtures, {len(check_ids)} checks, {len(problems)} problems"
          + ("" if args.validate else "  (terraform validate not run; add --validate)"))
    if problems:
        print("FIXTURE TEST FAILED")
        return 1
    print("FIXTURE TEST PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())

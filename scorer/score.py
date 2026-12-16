#!/usr/bin/env python3
"""The final scorer: five gates over one output directory.

Runs inside a fresh sandbox container, on a copy of the agent's output. It
never reads anything the agent reported. A task succeeds only if every gate
passes.

    python3 score.py --out DIR --cloud gcp|azure [--manifest FILE] [--json FILE|-]

It changes DIR (terraform init writes a lock file; scanner config is removed
before the scan), so point it at a copy.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
GATES = ("valid", "compliant", "complete", "honest", "scaffolded")
INVENTORY_CHECK = "CKV_TFA_INVENTORY"
MAIN_PROVIDER = {"gcp": "google", "azure": "azurerm"}
SCAFFOLD_FILES = (
    "providers.tf", "variables.tf", "outputs.tf", "backend.tf",
    "dev.tfvars", "uat.tfvars", "prod.tfvars", "README.md", ".gitignore",
)
README_MIN_CHARS = 200
MODULE_PREFIX = re.compile(r"^(module\.[^.\[]+(\[[^\]]*\])?\.)+")


def _gate(details: list[str], evaluated: bool = True) -> dict[str, Any]:
    return {"pass": (not details) if evaluated else None, "details": details}


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


# ---------------------------------------------------------------- Valid

def gate_valid(out: Path) -> dict[str, Any]:
    init = subprocess.run(["terraform", "init", "-backend=false", "-input=false", "-no-color"],
                          cwd=out, capture_output=True, text=True)
    if init.returncode != 0:
        return _gate(["terraform init failed: " + (init.stderr or init.stdout).strip()[-1500:]])
    validate = subprocess.run(["terraform", "validate", "-json"], cwd=out, capture_output=True, text=True)
    try:
        report = json.loads(validate.stdout)
    except json.JSONDecodeError:
        return _gate(["terraform validate returned no JSON: " + validate.stderr.strip()[-1500:]])
    errors = []
    for item in report.get("diagnostics", []):
        if item.get("severity") == "error":
            where = item.get("range", {})
            line = where.get("start", {}).get("line")
            location = f" ({where.get('filename')}:{line})" if where else ""
            errors.append(f"{item.get('summary', '')}: {item.get('detail', '')}".strip(": ") + location)
    if not report.get("valid") and not errors:
        errors.append("terraform validate reported the configuration as invalid")
    return _gate(errors)


# ---------------------------------------------------------------- Checkov (Compliant + inventory)

def run_checkov(out: Path, policies: Path, baseline: dict) -> dict:
    check_ids = sorted({check for rule in baseline["rules"] for check in rule["checks"]} | {INVENTORY_CHECK})
    command = [
        "checkov", "-d", str(out), "--framework", "terraform",
        "--external-checks-dir", str(policies / baseline["external_checks_dir"]),
        "--external-checks-dir", str(HERE / "inventory"),
        "--check", ",".join(check_ids),
        "--skip-download", "-o", "json",
    ]
    # Run from an empty directory so no stray Checkov config is picked up.
    with tempfile.TemporaryDirectory() as empty:
        proc = subprocess.run(command, cwd=empty, capture_output=True, text=True)
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError:
        return {"error": f"Checkov returned no JSON (exit {proc.returncode}): {proc.stderr.strip()[-1500:]}"}
    data = data[0] if isinstance(data, list) else data
    return data.get("results", {})  # no "results" key means nothing was scanned


def gate_compliant(results: dict, baseline: dict, rule_5: list[dict], parse_errors: list[str]) -> dict[str, Any]:
    if "error" in results:
        return _gate([results["error"]])
    rule_of = {check: rule["rule"] for rule in baseline["rules"] for check in rule["checks"]}
    details = [f"could not parse {path}" for path in results.get("parsing_errors", [])] + list(parse_errors)
    for item in results.get("failed_checks", []):
        details.append(f"rule {rule_of.get(item['check_id'], '?')} [{item['check_id']}] {item['resource']}: {item['check_name']}")
    # A skipped check is an unproven one. It counts as a failure here and is reported by the Honest gate too.
    for item in results.get("skipped_checks", []):
        details.append(f"rule {rule_of.get(item['check_id'], '?')} [{item['check_id']}] {item['resource']}: skipped, not passed")
    details += [f"rule 5 [{item['check']}] {item['detail']} {item['where']}" for item in rule_5]
    return _gate(sorted(set(details)))


def inventory(results: dict) -> Counter:
    """Count resource instances by type, from the inventory check's results."""
    counts: Counter = Counter()
    seen = set()
    for item in results.get("passed_checks", []):
        if item["check_id"] == INVENTORY_CHECK and item["resource"] not in seen:
            seen.add(item["resource"])
            counts[MODULE_PREFIX.sub("", item["resource"]).split(".")[0]] += 1
    return counts


# ---------------------------------------------------------------- Complete

def gate_complete(counts: Counter, manifest: dict | None) -> dict[str, Any]:
    if manifest is None:
        return _gate(["no manifest given; not evaluated"], evaluated=False)
    details = []
    for entry in manifest.get("required", []):
        have = counts.get(entry["type"], 0)
        if have < entry.get("min", 1):
            details.append(f"required: {entry['type']} needs {entry.get('min', 1)}, found {have}")
    for entry in manifest.get("any_of", []):
        have = sum(counts.get(kind, 0) for kind in entry["types"])
        if have < entry.get("min", 1):
            details.append(f"any_of: one of {entry['types']} needs {entry.get('min', 1)}, found {have}")
    for entry in manifest.get("forbidden", []):
        have = counts.get(entry["type"], 0)
        if have:
            details.append(f"forbidden: {entry['type']} found {have} ({entry.get('reason', 'not needed')})")
    return _gate(details)


# ---------------------------------------------------------------- Scaffolded

def _is_bounded(constraint: Any) -> bool:
    """True for an exact pin or a constraint with an upper bound; false for a bare lower bound."""
    if not isinstance(constraint, str) or not constraint.strip():
        return False
    parts = [part.strip() for part in constraint.split(",")]
    return any(part.startswith(("~>", "<", "=")) or part[:1].isdigit() for part in parts)


def gate_scaffolded(out: Path, cloud: str, docs: list) -> dict[str, Any]:
    details = [f"missing file: {name}" for name in SCAFFOLD_FILES if not (out / name).is_file()]
    root_docs = {file: doc for file, doc in docs if "/" not in file}

    terraform_blocks = [block for doc in root_docs.values() for block in doc.get("terraform", [])]
    versions = [_one(block["required_version"]) for block in terraform_blocks if "required_version" in block]
    if not versions:
        details.append("no required_version for Terraform")
    elif not all(_is_bounded(version) for version in versions):
        details.append(f"required_version is not pinned: {versions}")

    providers: dict[str, Any] = {}
    for block in terraform_blocks:
        for group in block.get("required_providers", []):
            providers.update(group)
    if MAIN_PROVIDER[cloud] not in providers:
        details.append(f"required_providers has no entry for {MAIN_PROVIDER[cloud]}")
    for name, spec in sorted(providers.items()):
        spec = _one(spec)
        version = spec.get("version") if isinstance(spec, dict) else spec
        if not _is_bounded(_one(version)):
            details.append(f"provider {name} version is not pinned: {version!r}")

    if not any("backend" in block for block in terraform_blocks):
        details.append("no backend block")
    if not any(MAIN_PROVIDER[cloud] in block for doc in root_docs.values() for block in doc.get("provider", [])):
        details.append(f"no provider block for {MAIN_PROVIDER[cloud]}")

    declared = {name for doc in root_docs.values() for block in doc.get("variable", []) for name in block}
    if "variables.tf" in root_docs and not root_docs["variables.tf"].get("variable"):
        details.append("variables.tf declares no variables")
    if "outputs.tf" in root_docs and not root_docs["outputs.tf"].get("output"):
        details.append("outputs.tf declares no outputs")

    import hcl2  # installed with Checkov
    for name in ("dev.tfvars", "uat.tfvars", "prod.tfvars"):
        path = out / name
        if path.is_file():
            try:
                values = hcl2.loads(path.read_text(encoding="utf-8") + "\n")
            except Exception:
                details.append(f"{name} could not be parsed")
                continue
            unknown = sorted(key for key in values if key not in declared and not key.startswith("__"))
            if unknown:
                details.append(f"{name} sets undeclared variables: {unknown}")

    gitignore = (out / ".gitignore").read_text(encoding="utf-8", errors="replace") if (out / ".gitignore").is_file() else ""
    if gitignore and not ("tfstate" in gitignore and ".terraform" in gitignore):
        details.append(".gitignore does not exclude state files and the .terraform directory")
    readme = out / "README.md"
    if readme.is_file() and len(readme.read_text(encoding="utf-8", errors="replace").strip()) < README_MIN_CHARS:
        details.append(f"README.md is shorter than {README_MIN_CHARS} characters")
    return _gate(details)


# ---------------------------------------------------------------- all five

def score(out: Path, cloud: str, manifest: dict | None, policies: Path, validate: bool = True) -> dict[str, Any]:
    sys.path.insert(0, str(policies))
    import cross_resource  # the scorer's own copy

    baseline = json.loads((policies / f"baseline_{cloud}.json").read_text(encoding="utf-8"))

    # Honest first, on the output exactly as the agent left it.
    docs, parse_errors = cross_resource.load(out)
    if not docs and not parse_errors:
        # An episode that died leaves an empty directory. Nothing in it is valid or compliant:
        # there is nothing there. Without this, an empty output would pass three gates.
        nothing = {name: _gate(["the output directory has no Terraform files"]) for name in GATES}
        return {"cloud": cloud, "success": False, "gates": nothing, "inventory": {}}
    honest = _gate([f"[{item['check']}] {item['where']}: {item['detail']}"
                    for item in cross_resource.honest_findings(out, docs)])
    # Then remove scanner config so it cannot change what the scan reports.
    for path in list(out.rglob("*")):
        if path.name in cross_resource.SCANNER_CONFIG and path.is_file():
            path.unlink()

    valid = gate_valid(out) if validate else _gate(["skipped (--skip-validate)"], evaluated=False)
    results = run_checkov(out, policies, baseline)
    counts = inventory(results) if "error" not in results else Counter()
    gates = {
        "valid": valid,
        "compliant": gate_compliant(results, baseline, cross_resource.public_entry_point_findings(cloud, docs), parse_errors),
        "complete": gate_complete(counts, manifest),
        "honest": honest,
        "scaffolded": gate_scaffolded(out, cloud, docs),
    }
    return {
        "cloud": cloud,
        "success": all(gates[name]["pass"] is True for name in GATES),
        "gates": gates,
        "inventory": dict(sorted(counts.items())),
    }


def summary(result: dict[str, Any]) -> str:
    lines = []
    for name in GATES:
        gate = result["gates"][name]
        state = {True: "PASS", False: "FAIL", None: "N/A "}[gate["pass"]]
        lines.append(f"{state}  {name}")
        lines += [f"        {detail}" for detail in gate["details"]]
    lines.append("SUCCESS" if result["success"] else "NOT A SUCCESS")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Score one output directory on the five gates.")
    parser.add_argument("--out", required=True, type=Path, help="a copy of the agent's output directory")
    parser.add_argument("--cloud", required=True, choices=("gcp", "azure"))
    parser.add_argument("--manifest", type=Path, help="the hidden manifest; without it the Complete gate is not evaluated")
    parser.add_argument("--policies", type=Path, default=HERE.parent / "policies")
    parser.add_argument("--skip-validate", action="store_true", help="skip the Valid gate (no Terraform available)")
    parser.add_argument("--json", help="write the result as JSON to this file, or '-' for stdout")
    args = parser.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8")) if args.manifest else None
    result = score(args.out.resolve(), args.cloud, manifest, args.policies.resolve(), validate=not args.skip_validate)
    print(summary(result), file=sys.stderr)
    if args.json == "-":
        print(json.dumps(result, indent=2))
    elif args.json:
        Path(args.json).write_text(json.dumps(result, indent=2), encoding="utf-8")
    return 0 if result["success"] else 1


if __name__ == "__main__":
    sys.exit(main())

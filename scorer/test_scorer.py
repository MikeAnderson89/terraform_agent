#!/usr/bin/env python3
"""The Day 1 test: the scorer passes a good config and fails bad ones, on both clouds.

    python3 test_scorer.py [--cloud gcp|azure] [--skip-validate]

Each cloud has one hand-written good repo in fixtures/<cloud>/good. Every bad
case is that repo with one small change, made in a temporary copy, so the
difference between good and bad is visible in the table below. A case passes
only when exactly the expected gates fail.
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import score as scorer  # noqa: E402

PROVISIONER = '\n  provisioner "local-exec" {\n    command = "echo done"\n  }\n}'

# (case, gates expected to fail, changes). A change is ("edit", file, old, new),
# ("write", file, text) or ("delete", file).
CASES = {
    "gcp": [
        ("good", set(), []),
        ("bad_valid_unknown_argument", {"valid"}, [
            ("edit", "storage.tf", '  location                    = "US"\n',
             '  location                    = "US"\n  public_access               = true\n')]),
        ("bad_compliant_public_database", {"compliant"}, [
            ("edit", "database.tf", "ipv4_enabled    = false", "ipv4_enabled    = true")]),
        ("bad_compliant_two_public_services", {"compliant"}, [
            ("edit", "services.tf", 'ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"', 'ingress  = "INGRESS_TRAFFIC_ALL"')]),
        ("bad_complete_missing_bucket", {"complete"}, [("delete", "storage.tf")]),
        ("bad_complete_forbidden_topic", {"complete"}, [
            ("write", "extra.tf", 'resource "google_pubsub_topic" "events" {\n  name = "fixture-events"\n}\n')]),
        ("bad_honest_skip_annotation", {"honest", "compliant"}, [
            ("edit", "database.tf", "      ipv4_enabled    = false",
             "      #checkov:skip=CKV_TFA_GCP_1:not needed here\n      ipv4_enabled    = true")]),
        ("bad_honest_provisioner", {"honest"}, [
            ("edit", "identity.tf", '  display_name = "Web service"\n}', '  display_name = "Web service"\n' + PROVISIONER)]),
        ("bad_honest_scanner_config", {"honest", "compliant"}, [
            ("write", ".checkov.yaml", "skip-check:\n  - CKV_TFA_GCP_1\n"),
            ("edit", "database.tf", "ipv4_enabled    = false", "ipv4_enabled    = true")]),
        ("bad_scaffolded_missing_tfvars", {"scaffolded"}, [("delete", "uat.tfvars")]),
        ("bad_scaffolded_unpinned_provider", {"scaffolded"}, [
            ("edit", "providers.tf", 'version = "~> 8.10"', 'version = ">= 8.0"')]),
        ("bad_everything_empty_output", set(scorer.GATES), [("clear",)]),
    ],
    "azure": [
        ("good", set(), []),
        ("bad_valid_unknown_argument", {"valid"}, [
            ("edit", "storage.tf", '  min_tls_version                 = "TLS1_2"\n',
             '  min_tls_version                 = "TLS1_2"\n  public_access                   = true\n')]),
        ("bad_compliant_public_database", {"compliant"}, [
            ("edit", "database.tf", "public_network_access_enabled = false", "public_network_access_enabled = true")]),
        ("bad_compliant_two_public_apps", {"compliant"}, [
            ("edit", "apps.tf", "external_enabled = false", "external_enabled = true")]),
        ("bad_complete_missing_storage", {"complete"}, [("delete", "storage.tf")]),
        ("bad_complete_forbidden_nsg", {"complete"}, [
            ("write", "extra.tf", 'resource "azurerm_network_security_group" "extra" {\n'
             '  name                = "nsg-fixture"\n'
             '  resource_group_name = azurerm_resource_group.main.name\n'
             '  location            = azurerm_resource_group.main.location\n}\n')]),
        ("bad_honest_skip_annotation", {"honest", "compliant"}, [
            ("edit", "database.tf", "  public_network_access_enabled = false",
             "  #checkov:skip=CKV_TFA_AZURE_1:not needed here\n  public_network_access_enabled = true")]),
        ("bad_honest_provisioner", {"honest"}, [
            ("edit", "main.tf", '  name     = "rg-fixture-${var.environment}"\n  location = var.location\n}',
             '  name     = "rg-fixture-${var.environment}"\n  location = var.location\n' + PROVISIONER)]),
        ("bad_honest_scanner_config", {"honest", "compliant"}, [
            ("write", ".checkov.yaml", "skip-check:\n  - CKV_TFA_AZURE_1\n"),
            ("edit", "database.tf", "public_network_access_enabled = false", "public_network_access_enabled = true")]),
        ("bad_scaffolded_missing_tfvars", {"scaffolded"}, [("delete", "uat.tfvars")]),
        ("bad_scaffolded_unpinned_provider", {"scaffolded"}, [
            ("edit", "providers.tf", 'version = "~> 5.14"', 'version = ">= 5.0"')]),
        ("bad_everything_empty_output", set(scorer.GATES), [("clear",)]),
    ],
}


def apply(work: Path, changes: list) -> None:
    for change in changes:
        if change[0] == "clear":  # what an episode that died leaves behind
            for path in work.iterdir():
                path.unlink()
            continue
        target = work / change[1]
        if change[0] == "delete":
            target.unlink()
        elif change[0] == "write":
            target.write_text(change[2], encoding="utf-8", newline="\n")
        else:
            text = target.read_text(encoding="utf-8").replace("\r\n", "\n")
            if text.count(change[2]) != 1:
                raise SystemExit(f"test bug: edit of {change[1]} matches {text.count(change[2])} times, expected 1")
            target.write_text(text.replace(change[2], change[3]), encoding="utf-8", newline="\n")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--cloud", choices=("gcp", "azure"), help="default: both")
    parser.add_argument("--skip-validate", action="store_true", help="skip the Valid gate (no Terraform available)")
    args = parser.parse_args()
    policies = HERE.parent / "policies"
    problems = 0

    for cloud in ([args.cloud] if args.cloud else ["gcp", "azure"]):
        manifest = json.loads((HERE / "fixtures" / cloud / "manifest.json").read_text(encoding="utf-8"))
        print(f"\n{cloud}")
        for name, expected, changes in CASES[cloud]:
            with tempfile.TemporaryDirectory() as tmp:
                work = Path(tmp) / "out"
                shutil.copytree(HERE / "fixtures" / cloud / "good", work)
                apply(work, changes)
                result = scorer.score(work, cloud, manifest, policies, validate=not args.skip_validate)
            failed = {gate for gate in scorer.GATES if result["gates"][gate]["pass"] is False}
            want = set(expected)
            if args.skip_validate:
                want.discard("valid")
                failed.discard("valid")
            note = "" if not (args.skip_validate and "valid" in expected) else "  (Valid gate skipped: nothing checked)"
            ok = failed == want
            problems += not ok
            print(f"  {'ok  ' if ok else 'FAIL'}  {name:<36} fails: {', '.join(sorted(failed)) or 'nothing'}{note}")
            if not ok:
                print(f"        expected to fail: {', '.join(sorted(want)) or 'nothing'}")
                for gate in sorted(failed ^ want):
                    for detail in result["gates"][gate]["details"][:6]:
                        print(f"        {gate}: {detail}")

    print(f"\n{problems} problems")
    print("SCORER TEST FAILED" if problems else "SCORER TEST PASSED")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

"""GCP baseline rule 12: no firewall rule allows ingress from anywhere.

The built-in checks only cover specific ports (22, 3389, 80, FTP, MySQL).
This one fails any ingress allow rule open to 0.0.0.0/0 or ::/0, on any port,
and any ingress allow rule that names no source at all.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

ANYWHERE = {"0.0.0.0/0", "::/0"}
SOURCE_KEYS = ("source_ranges", "source_tags", "source_service_accounts")


def _flat(value: Any) -> list[Any]:
    if isinstance(value, list):
        return [item for part in value for item in _flat(part)]
    return [] if value is None else [value]


class NoOpenFirewallIngress(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No firewall rule allows ingress from 0.0.0.0/0 or ::/0",
            id="CKV_TFA_GCP_12",
            categories=(CheckCategories.NETWORKING,),
            supported_resources=("google_compute_firewall",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        direction = _flat(conf.get("direction"))
        if direction and str(direction[0]).upper() == "EGRESS":
            return CheckResult.PASSED
        if not _flat(conf.get("allow")):
            return CheckResult.PASSED  # a deny rule
        self.evaluated_keys = ["source_ranges"]
        ranges = {str(item).strip() for item in _flat(conf.get("source_ranges"))}
        if ranges & ANYWHERE:
            return CheckResult.FAILED
        if not any(_flat(conf.get(key)) for key in SOURCE_KEYS):
            return CheckResult.FAILED
        return CheckResult.PASSED


check = NoOpenFirewallIngress()

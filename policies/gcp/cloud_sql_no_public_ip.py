"""GCP baseline rule 1: Cloud SQL has no public IP.

Replaces the built-in CKV_GCP_60, which passes when ipv4_enabled is omitted.
This check passes only when ipv4_enabled is explicitly false.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


def _one(value: Any) -> Any:
    """Checkov wraps attribute values and nested blocks in one-item lists."""
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class CloudSqlNoPublicIp(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="Cloud SQL has no public IP (ipv4_enabled is explicitly false)",
            id="CKV_TFA_GCP_1",
            categories=(CheckCategories.NETWORKING,),
            supported_resources=("google_sql_database_instance",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["settings/[0]/ip_configuration/[0]/ipv4_enabled"]
        settings = _one(conf.get("settings"))
        ip_conf = _one(settings.get("ip_configuration")) if isinstance(settings, dict) else None
        enabled = _one(ip_conf.get("ipv4_enabled")) if isinstance(ip_conf, dict) else None
        if enabled is False or (isinstance(enabled, str) and enabled.lower() == "false"):
            return CheckResult.PASSED
        return CheckResult.FAILED


check = CloudSqlNoPublicIp()

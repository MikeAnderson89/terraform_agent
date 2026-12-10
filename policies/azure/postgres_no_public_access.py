"""Azure baseline rule 1: PostgreSQL Flexible Server has public network access off.

The built-in CKV_AZURE_68 covers the retired single-server resource only.
Passes only when public_network_access_enabled is explicitly false.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


def _one(value: Any) -> Any:
    """Checkov wraps attribute values and nested blocks in one-item lists."""
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class PostgresNoPublicAccess(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="PostgreSQL Flexible Server has public network access off (set explicitly)",
            id="CKV_TFA_AZURE_1",
            categories=(CheckCategories.NETWORKING,),
            supported_resources=("azurerm_postgresql_flexible_server",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["public_network_access_enabled"]
        value = _one(conf.get("public_network_access_enabled"))
        if value is False or (isinstance(value, str) and value.lower() == "false"):
            return CheckResult.PASSED
        return CheckResult.FAILED


check = PostgresNoPublicAccess()

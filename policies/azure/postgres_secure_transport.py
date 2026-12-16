"""Azure baseline rule 2: PostgreSQL requires encrypted connections.

Azure turns require_secure_transport on by default, so the only way to break
the rule is a server configuration resource that turns it off. This check
fails that resource. Every other server configuration passes.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

OFF_VALUES = {"off", "false", "0"}


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class PostgresSecureTransport(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="PostgreSQL Flexible Server does not turn off require_secure_transport",
            id="CKV_TFA_AZURE_2",
            categories=(CheckCategories.ENCRYPTION,),
            supported_resources=("azurerm_postgresql_flexible_server_configuration",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["name", "value"]
        name = str(_one(conf.get("name")) or "").strip().lower()
        value = str(_one(conf.get("value"))).strip().lower()
        if name == "require_secure_transport" and value in OFF_VALUES:
            return CheckResult.FAILED
        return CheckResult.PASSED


check = PostgresSecureTransport()

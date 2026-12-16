"""Azure baseline rule 6: Container Apps and jobs use a user-assigned identity.

Checkov has no Container App checks. Fails when the identity block is missing,
is system-assigned only, or lists no identity IDs.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


def _flat(value: Any) -> list[Any]:
    if isinstance(value, list):
        return [item for part in value for item in _flat(part)]
    return [] if value is None else [value]


class ContainerAppUserAssignedIdentity(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="Container Apps and jobs use a user-assigned identity",
            id="CKV_TFA_AZURE_6",
            categories=(CheckCategories.IAM,),
            supported_resources=("azurerm_container_app", "azurerm_container_app_job"),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["identity/[0]/type", "identity/[0]/identity_ids"]
        identity = _one(conf.get("identity"))
        if not isinstance(identity, dict):
            return CheckResult.FAILED
        kind = str(_one(identity.get("type")) or "")
        if "userassigned" not in kind.lower():
            return CheckResult.FAILED
        if not _flat(identity.get("identity_ids")):
            return CheckResult.FAILED
        return CheckResult.PASSED


check = ContainerAppUserAssignedIdentity()

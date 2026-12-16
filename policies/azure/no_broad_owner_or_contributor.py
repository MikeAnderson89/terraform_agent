"""Azure baseline rule 7: no Owner or Contributor at subscription or resource group scope.

The built-in CKV_AZURE_39 covers custom role definitions, not role assignments.
An Owner or Contributor assignment passes only when its scope is clearly one
resource. A scope that cannot be classified (a variable, a module output)
fails, so an unknown scope is never treated as a narrow one.
"""
from __future__ import annotations

import re
from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

BROAD_ROLE_NAMES = {"owner", "contributor"}
# Built-in role definition IDs for Owner and Contributor.
BROAD_ROLE_IDS = ("8e3af657-a8ff-443c-a75c-2fe8c4bcb635", "b24988ac-6180-42a0-ab88-20f7382dd24c")

# A literal ARM ID that goes below the resource group.
NARROW_LITERAL = re.compile(r"^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/.+", re.IGNORECASE)
# A reference to one resource's ID, other than a resource group, subscription or management group.
NARROW_REFERENCE = re.compile(
    r"^\s*(\$\{\s*)?azurerm_(?!resource_group\.|subscription\.|management_group\.)[a-z0-9_]+\.[^.\s]+\.(id|resource_id)\s*\}?\s*$"
)


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class NoBroadOwnerOrContributor(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No Owner or Contributor role assignment at subscription or resource group scope",
            id="CKV_TFA_AZURE_7",
            categories=(CheckCategories.IAM,),
            supported_resources=("azurerm_role_assignment",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["role_definition_name", "role_definition_id", "scope"]
        name = str(_one(conf.get("role_definition_name")) or "").strip().lower()
        role_id = str(_one(conf.get("role_definition_id")) or "").lower()
        if name not in BROAD_ROLE_NAMES and not any(guid in role_id for guid in BROAD_ROLE_IDS):
            return CheckResult.PASSED
        scope = _one(conf.get("scope"))
        if isinstance(scope, str) and (NARROW_LITERAL.match(scope.strip()) or NARROW_REFERENCE.match(scope)):
            return CheckResult.PASSED
        return CheckResult.FAILED


check = NoBroadOwnerOrContributor()

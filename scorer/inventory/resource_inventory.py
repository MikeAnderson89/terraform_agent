"""Lists every resource instance in the configuration. Always passes.

The scorer reads this check's results to count resources by type for the
Complete gate. Going through Checkov means count, for_each and local modules
are expanded the same way the baseline checks see them, with no credentials
and no plan.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


class ResourceInventory(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="Resource inventory (scorer only; always passes)",
            id="CKV_TFA_INVENTORY",
            categories=(CheckCategories.GENERAL_SECURITY,),
            supported_resources=("*",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        return CheckResult.PASSED


check = ResourceInventory()

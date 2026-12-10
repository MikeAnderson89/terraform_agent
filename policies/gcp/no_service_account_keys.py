"""GCP baseline rule 11: no service account keys are created.

The resource type is forbidden, so every instance fails.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


class NoServiceAccountKeys(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No service account keys are created",
            id="CKV_TFA_GCP_11",
            categories=(CheckCategories.IAM,),
            supported_resources=("google_service_account_key",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        return CheckResult.FAILED


check = NoServiceAccountKeys()

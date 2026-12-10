"""Azure baseline rule 11: no application passwords (client secrets) are created.

The Azure counterpart of "no service account keys". The resource type is
forbidden, so every instance fails.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


class NoApplicationPasswords(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No Entra application passwords are created",
            id="CKV_TFA_AZURE_11",
            categories=(CheckCategories.IAM,),
            supported_resources=("azuread_application_password",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        return CheckResult.FAILED


check = NoApplicationPasswords()

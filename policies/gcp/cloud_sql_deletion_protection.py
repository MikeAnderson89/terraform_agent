"""GCP baseline rule 4: Cloud SQL has deletion protection on.

Requires deletion_protection to be set to true explicitly, so the result does
not depend on the provider's default.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class CloudSqlDeletionProtection(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="Cloud SQL has deletion protection on (set explicitly)",
            id="CKV_TFA_GCP_4",
            categories=(CheckCategories.BACKUP_AND_RECOVERY,),
            supported_resources=("google_sql_database_instance",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["deletion_protection"]
        value = _one(conf.get("deletion_protection"))
        if value is True or (isinstance(value, str) and value.lower() == "true"):
            return CheckResult.PASSED
        return CheckResult.FAILED


check = CloudSqlDeletionProtection()

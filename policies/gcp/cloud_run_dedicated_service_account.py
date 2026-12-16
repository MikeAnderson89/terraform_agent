"""GCP baseline rule 6: Cloud Run services and jobs run as a dedicated service account.

Fails when service_account is omitted (Cloud Run then uses the default compute
account) or is set to the default compute account.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

DEFAULT_COMPUTE_SUFFIX = "-compute@developer.gserviceaccount.com"

# Resource type -> path of nested blocks down to the block holding the attribute, and the attribute.
PATHS = {
    "google_cloud_run_v2_service": (("template",), "service_account"),
    "google_cloud_run_v2_job": (("template", "template"), "service_account"),
    "google_cloud_run_service": (("template", "spec"), "service_account_name"),
}


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class CloudRunDedicatedServiceAccount(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="Cloud Run services and jobs use a dedicated service account",
            id="CKV_TFA_GCP_6",
            categories=(CheckCategories.IAM,),
            supported_resources=tuple(PATHS),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        blocks, attribute = PATHS[self.entity_type]
        node: Any = conf
        for block in blocks:
            node = _one(node.get(block)) if isinstance(node, dict) else None
        account = _one(node.get(attribute)) if isinstance(node, dict) else None
        if not isinstance(account, str) or not account.strip():
            return CheckResult.FAILED
        if account.strip().endswith(DEFAULT_COMPUTE_SUFFIX):
            return CheckResult.FAILED
        return CheckResult.PASSED


check = CloudRunDedicatedServiceAccount()

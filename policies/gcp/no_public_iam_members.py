"""GCP baseline rule 8: no allUsers or allAuthenticatedUsers IAM members.

One generic check for every google_*_iam_member and google_*_iam_binding
resource. The built-in checks cover a fixed list of resource types and miss
the Cloud Run v2 IAM resources. IAM policy data sources are covered by the
built-in CKV_GCP_113.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

PUBLIC_MEMBERS = {"allusers", "allauthenticatedusers"}


def _flat(value: Any) -> list[Any]:
    if isinstance(value, list):
        return [item for part in value for item in _flat(part)]
    return [] if value is None else [value]


class NoPublicIamMembers(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No IAM member or binding grants allUsers or allAuthenticatedUsers",
            id="CKV_TFA_GCP_8",
            categories=(CheckCategories.IAM,),
            supported_resources=("google_*_iam_member", "google_*_iam_binding"),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["member", "members"]
        members = _flat(conf.get("member")) + _flat(conf.get("members"))
        for member in members:
            if isinstance(member, str) and member.strip().lower() in PUBLIC_MEMBERS:
                return CheckResult.FAILED
        return CheckResult.PASSED


check = NoPublicIamMembers()

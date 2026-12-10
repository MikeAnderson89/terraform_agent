"""GCP baseline rule 2: Cloud SQL requires encrypted connections.

Replaces the built-in CKV_GCP_6, which for Postgres and MySQL accepts only
TRUSTED_CLIENT_CERTIFICATE_REQUIRED. That is stricter than the rule: it demands
client certificates, not just encryption. This check accepts either mode that
refuses unencrypted connections, and fails when ssl_mode is omitted.
"""
from __future__ import annotations

from typing import Any

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

ENCRYPTED_MODES = {"ENCRYPTED_ONLY", "TRUSTED_CLIENT_CERTIFICATE_REQUIRED"}


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


class CloudSqlRequireSsl(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="Cloud SQL refuses unencrypted connections (ssl_mode set explicitly)",
            id="CKV_TFA_GCP_2",
            categories=(CheckCategories.ENCRYPTION,),
            supported_resources=("google_sql_database_instance",),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["settings/[0]/ip_configuration/[0]/ssl_mode"]
        settings = _one(conf.get("settings"))
        ip_conf = _one(settings.get("ip_configuration")) if isinstance(settings, dict) else None
        mode = _one(ip_conf.get("ssl_mode")) if isinstance(ip_conf, dict) else None
        return CheckResult.PASSED if isinstance(mode, str) and mode in ENCRYPTED_MODES else CheckResult.FAILED


check = CloudSqlRequireSsl()

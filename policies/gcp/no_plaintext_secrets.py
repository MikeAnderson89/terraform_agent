"""GCP baseline rule 9: secrets come from Secret Manager, with no plaintext values.

A heuristic, with known false negatives. It fails when:
  - a Cloud Run container env var with a secret-looking name is set with a
    plain `value` instead of a Secret Manager reference (value_source);
  - google_sql_user.password or google_secret_manager_secret_version.secret_data
    is a literal string. A variable with a literal default counts as a literal,
    because Checkov resolves variable defaults before the check runs.

It does not look at variable defaults that never reach one of these sinks, or
at secrets passed under innocent-looking names.
"""
from __future__ import annotations

import re
from typing import Any, Iterator

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

SECRET_NAME = re.compile(
    r"(pass(word|wd)?|secret|token|api[_-]?key|private[_-]?key|credential|"
    r"conn(ection)?[_-]?str(ing)?|database[_-]?url|(^|_)dsn$)",
    re.IGNORECASE,
)
# Names that point at a secret rather than hold one, e.g. DB_PASSWORD_SECRET_NAME.
POINTER_SUFFIX = re.compile(r"_(name|id|path|file|version|endpoint|host)$", re.IGNORECASE)

# An unresolved Terraform expression: ${...}, a function call, or a reference
# such as var.x, local.x, module.x.y, data.x.y.z, random_password.x.result.
REFERENCE = re.compile(
    r"^\s*(\$\{.*\}|[a-z0-9_]+\(.*\)|"
    r"(var|local|module|data|each|self|[a-z][a-z0-9]*_[a-z0-9_]+)\.[A-Za-z_].*)\s*$",
    re.DOTALL,
)

CONTAINER_PATHS = {
    "google_cloud_run_v2_service": ("template", "containers"),
    "google_cloud_run_v2_job": ("template", "template", "containers"),
    "google_cloud_run_service": ("template", "spec", "containers"),
}
LITERAL_SINKS = {
    "google_sql_user": ("password", "password_wo"),
    "google_secret_manager_secret_version": ("secret_data", "secret_data_wo"),
}


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


def _blocks(value: Any) -> Iterator[dict[str, Any]]:
    if isinstance(value, dict):
        yield value
    elif isinstance(value, list):
        for item in value:
            yield from _blocks(item)


def _is_literal(value: Any) -> bool:
    return isinstance(value, str) and bool(value.strip()) and not REFERENCE.match(value)


def _is_secret_name(name: Any) -> bool:
    return isinstance(name, str) and bool(SECRET_NAME.search(name)) and not POINTER_SUFFIX.search(name)


class NoPlaintextSecrets(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No plaintext secrets in Cloud Run env vars, SQL users or secret versions",
            id="CKV_TFA_GCP_9",
            categories=(CheckCategories.SECRETS,),
            supported_resources=tuple(CONTAINER_PATHS) + tuple(LITERAL_SINKS),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        for attribute in LITERAL_SINKS.get(self.entity_type, ()):
            if _is_literal(_one(conf.get(attribute))):
                self.evaluated_keys = [attribute]
                return CheckResult.FAILED

        path = CONTAINER_PATHS.get(self.entity_type)
        if path:
            nodes: list[dict[str, Any]] = [conf]
            for block in path:
                nodes = [child for node in nodes for child in _blocks(node.get(block))]
            for container in nodes:
                for env in _blocks(container.get("env")):
                    value = _one(env.get("value"))
                    if _is_secret_name(_one(env.get("name"))) and value not in (None, "", []):
                        self.evaluated_keys = ["/".join(path) + "/env/value"]
                        return CheckResult.FAILED
        return CheckResult.PASSED


check = NoPlaintextSecrets()

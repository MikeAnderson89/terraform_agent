"""Azure baseline rule 9: secrets come from Key Vault, with no plaintext values.

A heuristic, with known false negatives. It fails when:
  - a Container App or job `secret` block sets `value` instead of pointing at
    Key Vault with key_vault_secret_id;
  - a container env var with a secret-looking name is set with a plain `value`
    instead of `secret_name`;
  - azurerm_key_vault_secret.value or the PostgreSQL administrator password is
    a literal string. A variable with a literal default counts as a literal,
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
POINTER_SUFFIX = re.compile(r"_(name|id|path|file|version|endpoint|host|uri)$", re.IGNORECASE)

# An unresolved Terraform expression: ${...}, a function call, or a reference
# such as var.x, local.x, module.x.y, data.x.y.z, random_password.x.result.
REFERENCE = re.compile(
    r"^\s*(\$\{.*\}|[a-z0-9_]+\(.*\)|"
    r"(var|local|module|data|each|self|[a-z][a-z0-9]*_[a-z0-9_]+)\.[A-Za-z_].*)\s*$",
    re.DOTALL,
)

CONTAINER_APPS = ("azurerm_container_app", "azurerm_container_app_job")
LITERAL_SINKS = {
    "azurerm_key_vault_secret": ("value", "value_wo"),
    "azurerm_postgresql_flexible_server": ("administrator_password", "administrator_password_wo"),
}


def _one(value: Any) -> Any:
    return value[0] if isinstance(value, list) and len(value) == 1 else value


def _blocks(value: Any) -> Iterator[dict[str, Any]]:
    if isinstance(value, dict):
        yield value
    elif isinstance(value, list):
        for item in value:
            yield from _blocks(item)


def _is_set(value: Any) -> bool:
    return value not in (None, "", [])


# Where a password sits inside a built string: the userinfo of a URL, or a password=... pair.
PASSWORD_SLOT = re.compile(r"://[^:/@\s]*:([^@/]*)@|(?:password|pwd)\s*=\s*([^;&]*)", re.IGNORECASE)
URL = re.compile(r"^\s*[a-z][a-z0-9+.-]*://", re.IGNORECASE)
# Signs that part of a string is an expression, not typed text. Checkov sometimes keeps the
# ${...} around an interpolation and sometimes strips it, so both forms are recognised.
EXPRESSION = re.compile(
    r"\$\{|\b(var|local|module|data|each|self)\.[A-Za-z_]|\b[a-z][a-z0-9]*_[a-z0-9_]+\.[A-Za-z_]|\b[a-z][a-z0-9_]*\("
)


def _is_built(text: str) -> bool:
    return bool(EXPRESSION.search(text))


def _is_literal(value: Any) -> bool:
    """True when a secret's value is typed into the configuration rather than built from references.

    A connection string assembled from a generated password is not a typed secret, so for a
    string that mixes text and references, the password part decides.
    """
    if not isinstance(value, str) or not value.strip() or REFERENCE.match(value):
        return False
    slots = [match.group(1) or match.group(2) or "" for match in PASSWORD_SLOT.finditer(value)]
    if slots:
        return any(not _is_built(slot) for slot in slots)  # a typed password inside a built string
    if not _is_built(value):
        return True  # typed in full
    # Built, with no password part: a URL is an address, not a secret. Any other mix of text
    # and references is treated as typed, so an unknown never passes.
    return not URL.match(value)


def _is_secret_name(name: Any) -> bool:
    return isinstance(name, str) and bool(SECRET_NAME.search(name)) and not POINTER_SUFFIX.search(name)


class NoPlaintextSecrets(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No plaintext secrets in Container Apps, Key Vault secrets or database passwords",
            id="CKV_TFA_AZURE_9",
            categories=(CheckCategories.SECRETS,),
            supported_resources=CONTAINER_APPS + tuple(LITERAL_SINKS),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        for attribute in LITERAL_SINKS.get(self.entity_type, ()):
            if _is_literal(_one(conf.get(attribute))):
                self.evaluated_keys = [attribute]
                return CheckResult.FAILED

        if self.entity_type in CONTAINER_APPS:
            for secret in _blocks(conf.get("secret")):
                if _is_set(_one(secret.get("value"))):
                    self.evaluated_keys = ["secret/value"]
                    return CheckResult.FAILED
            for template in _blocks(conf.get("template")):
                containers = list(_blocks(template.get("container"))) + list(_blocks(template.get("init_container")))
                for container in containers:
                    for env in _blocks(container.get("env")):
                        if _is_secret_name(_one(env.get("name"))) and _is_set(_one(env.get("value"))):
                            self.evaluated_keys = ["template/container/env/value"]
                            return CheckResult.FAILED
        return CheckResult.PASSED


check = NoPlaintextSecrets()

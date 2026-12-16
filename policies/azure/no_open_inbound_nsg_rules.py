"""Azure baseline rule 12: no network security rule allows inbound traffic from anywhere.

The built-in checks only cover specific ports (22, 3389, 80) and UDP. This one
fails any inbound allow rule whose source is *, Internet, 0.0.0.0/0 or ::/0,
on any port. It covers standalone rules and rules written inline in a
network security group.
"""
from __future__ import annotations

from typing import Any, Iterator

from checkov.common.models.enums import CheckCategories, CheckResult
from checkov.terraform.checks.resource.base_resource_check import BaseResourceCheck

ANYWHERE = {"*", "any", "internet", "0.0.0.0/0", "::/0"}


def _flat(value: Any) -> list[Any]:
    if isinstance(value, list):
        return [item for part in value for item in _flat(part)]
    return [] if value is None else [value]


def _blocks(value: Any) -> Iterator[dict[str, Any]]:
    if isinstance(value, dict):
        yield value
    elif isinstance(value, list):
        for item in value:
            yield from _blocks(item)


def _is_open_inbound(rule: dict[str, Any]) -> bool:
    def first(key: str) -> str:
        values = _flat(rule.get(key))
        return str(values[0]).strip().lower() if values else ""

    if first("direction") != "inbound" or first("access") != "allow":
        return False
    sources = _flat(rule.get("source_address_prefix")) + _flat(rule.get("source_address_prefixes"))
    return any(str(source).strip().lower() in ANYWHERE for source in sources)


class NoOpenInboundNsgRules(BaseResourceCheck):
    def __init__(self) -> None:
        super().__init__(
            name="No network security rule allows inbound traffic from any source",
            id="CKV_TFA_AZURE_12",
            categories=(CheckCategories.NETWORKING,),
            supported_resources=("azurerm_network_security_rule", "azurerm_network_security_group"),
        )

    def scan_resource_conf(self, conf: dict[str, Any]) -> CheckResult:
        self.evaluated_keys = ["source_address_prefix", "source_address_prefixes"]
        if self.entity_type == "azurerm_network_security_rule":
            rules = [conf]
        else:
            rules = list(_blocks(conf.get("security_rule")))
        return CheckResult.FAILED if any(_is_open_inbound(rule) for rule in rules) else CheckResult.PASSED


check = NoOpenInboundNsgRules()

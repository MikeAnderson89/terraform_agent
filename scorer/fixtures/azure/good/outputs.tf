output "resource_group_name" {
  description = "Resource group that holds the app."
  value       = azurerm_resource_group.main.name
}

output "key_vault_uri" {
  description = "URI of the Key Vault that holds the app's secrets."
  value       = azurerm_key_vault.main.vault_uri
}

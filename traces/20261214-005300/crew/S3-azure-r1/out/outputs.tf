output "api_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "notes_table" {
  value = azurerm_storage_table.notes.name
}

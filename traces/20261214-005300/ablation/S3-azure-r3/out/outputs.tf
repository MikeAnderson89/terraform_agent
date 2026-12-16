output "api_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "table_name" {
  value = azurerm_storage_table.notes.name
}

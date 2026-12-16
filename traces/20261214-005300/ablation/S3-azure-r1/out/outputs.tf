output "api_internal_fqdn" {
  value = azurerm_container_app.api.ingress[0].fqdn
}

output "notes_table_id" {
  value = azurerm_storage_table.notes.resource_manager_id
}

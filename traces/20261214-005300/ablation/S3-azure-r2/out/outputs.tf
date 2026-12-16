output "app_hostname" {
  value = azurerm_container_app.notes.ingress[0].fqdn
}

output "notes_table_id" {
  value = azurerm_storage_table.notes.id
}

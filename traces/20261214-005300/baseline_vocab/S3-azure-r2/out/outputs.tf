output "api_url" {
  description = "HTTPS entry point for the notes API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "notes_container_id" {
  description = "Azure resource ID of the key-value data container."
  value       = azurerm_cosmosdb_sql_container.notes.id
}

output "web_url" {
  description = "HTTPS endpoint for the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "database_host" {
  description = "PostgreSQL hostname for schema administration from the private network."
  value       = azurerm_postgresql_flexible_server.app.fqdn
}

output "database_url_secret_id" {
  description = "Key Vault URI, not the connection string itself."
  value       = azurerm_key_vault_secret.database_url.versionless_id
}

output "api_url" {
  description = "HTTPS entry point for the notes API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "api_url" {
  description = "Stable HTTPS endpoint for the notes API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

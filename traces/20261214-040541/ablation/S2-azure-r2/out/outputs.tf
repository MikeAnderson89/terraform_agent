output "api_url" {
  description = "HTTPS base URL of the quote API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

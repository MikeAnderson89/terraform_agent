output "api_url" {
  description = "Public HTTPS endpoint of the notes API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "app_url" {
  description = "HTTPS endpoint for the Flask server."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

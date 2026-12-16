output "app_url" {
  description = "Public HTTPS endpoint for the Flask application."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

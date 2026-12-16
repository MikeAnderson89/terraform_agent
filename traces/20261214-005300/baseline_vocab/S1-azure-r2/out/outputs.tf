output "web_url" {
  description = "Public HTTPS URL for the Flask application."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "web_url" {
  description = "Public HTTPS URL of the Flask application."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

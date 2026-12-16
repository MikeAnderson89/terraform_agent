output "web_url" {
  description = "Stable HTTPS endpoint for the Flask application."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

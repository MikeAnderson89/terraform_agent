output "site_url" {
  description = "HTTPS endpoint for the Flask site."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "site_url" {
  description = "Public HTTPS URL of the Flask site."
  value       = "https://${azurerm_container_app.site.ingress[0].fqdn}"
}

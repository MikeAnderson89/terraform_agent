output "site_url" {
  description = "Public HTTPS address for the bakery site."
  value       = "https://${azurerm_container_app.site.ingress[0].fqdn}"
}

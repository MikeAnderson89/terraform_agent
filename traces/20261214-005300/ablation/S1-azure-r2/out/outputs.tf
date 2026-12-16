output "site_url" {
  description = "HTTPS endpoint of the bakery site."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

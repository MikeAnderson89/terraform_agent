output "site_url" {
  value = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "url" {
  description = "HTTPS endpoint of the Flask service."
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

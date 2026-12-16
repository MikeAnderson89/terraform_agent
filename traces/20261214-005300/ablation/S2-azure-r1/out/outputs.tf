output "quote_url" {
  description = "HTTPS endpoint of the quote API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}/quote"
}

output "quote_url" {
  description = "HTTPS endpoint for the quote API."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}/quote"
}

output "quote_url" {
  description = "HTTPS endpoint for a quote."
  value       = "https://${azurerm_container_app.quote.ingress[0].fqdn}/quote"
}

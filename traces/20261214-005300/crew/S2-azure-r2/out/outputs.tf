output "service_url" {
  description = "HTTPS base URL for /quote and /healthz."
  value       = "https://${azurerm_container_app.quote.ingress[0].fqdn}"
}

output "api_url" {
  description = "Base URL for /quote and /healthz."
  value       = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}

output "service_uri" {
  description = "URI of the internal-ingress quote API."
  value       = google_cloud_run_v2_service.quote.uri
}

output "runtime_identity" {
  description = "Dedicated runtime service account email."
  value       = google_service_account.quote.email
}

output "service_uri" {
  description = "URI of the internal quote API."
  value       = google_cloud_run_v2_service.quote.uri
}

output "runtime_identity" {
  description = "Email of the quote API runtime service account."
  value       = google_service_account.quote.email
}

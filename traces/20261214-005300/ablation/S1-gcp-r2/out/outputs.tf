output "service_uri" {
  description = "Cloud Run endpoint; invocation requires authorization."
  value       = google_cloud_run_v2_service.site.uri
}

output "runtime_identity" {
  description = "Service account used by the bakery application."
  value       = google_service_account.site.email
}

output "service_uri" {
  description = "Quote API URI (internal ingress only)."
  value       = google_cloud_run_v2_service.api.uri
}

output "runtime_identity" {
  description = "Dedicated Cloud Run service account email."
  value       = google_service_account.runtime.email
}

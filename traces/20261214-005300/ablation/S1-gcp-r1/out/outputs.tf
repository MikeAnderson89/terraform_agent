output "service_uri" {
  description = "Cloud Run service URI; access requires invoker permission."
  value       = google_cloud_run_v2_service.site.uri
}

output "runtime_identity" {
  description = "Email of the dedicated runtime service account."
  value       = google_service_account.site.email
}

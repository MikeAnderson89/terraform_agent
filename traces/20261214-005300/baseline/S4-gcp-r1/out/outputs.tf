output "service_uri" {
  description = "HTTPS endpoint. Requests require Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_identity" {
  description = "Dedicated service identity used by the web revision."
  value       = google_service_account.web.email
}

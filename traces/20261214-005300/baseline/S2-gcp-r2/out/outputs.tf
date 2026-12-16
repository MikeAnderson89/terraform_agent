output "service_uri" {
  description = "HTTPS endpoint; callers need Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_service_account" {
  description = "Dedicated identity used by the web service."
  value       = google_service_account.web.email
}

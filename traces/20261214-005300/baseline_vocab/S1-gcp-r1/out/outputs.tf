output "service_url" {
  description = "HTTPS endpoint for authorized Cloud Run callers."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_service_account" {
  description = "Email of the dedicated web service identity."
  value       = google_service_account.web.email
}

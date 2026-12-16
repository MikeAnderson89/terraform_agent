output "service_url" {
  description = "HTTPS endpoint for IAM-authorized callers."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_service_account" {
  description = "Email of the dedicated Cloud Run runtime identity."
  value       = google_service_account.web.email
}

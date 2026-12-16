output "service_url" {
  description = "HTTPS endpoint of the IAM-protected Flask service."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_service_account" {
  description = "Email of the service account used by the web container."
  value       = google_service_account.web.email
}

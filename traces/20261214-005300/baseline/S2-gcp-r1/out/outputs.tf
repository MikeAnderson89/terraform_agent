output "service_url" {
  description = "HTTPS endpoint; callers must be authorized to invoke the service."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_identity" {
  value = google_service_account.web.email
}

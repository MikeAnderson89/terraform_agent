output "service_url" {
  description = "HTTPS endpoint; invocation requires Cloud Run Invoker permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "service_identity" {
  description = "Runtime identity of the web service."
  value       = google_service_account.web.email
}

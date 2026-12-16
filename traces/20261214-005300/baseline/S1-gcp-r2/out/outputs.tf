output "service_url" {
  description = "HTTPS URL of the Flask service; invocation requires Cloud Run Invoker permission."
  value       = google_cloud_run_v2_service.web.uri
}

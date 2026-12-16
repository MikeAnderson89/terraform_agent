output "service_url" {
  description = "Notes API URL; invocation requires Cloud Run Invoker access."
  value       = google_cloud_run_v2_service.api.uri
}

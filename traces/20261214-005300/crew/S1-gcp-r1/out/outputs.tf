output "service_url" {
  description = "Cloud Run endpoint; invocation requires authorization."
  value       = google_cloud_run_v2_service.web.uri
}

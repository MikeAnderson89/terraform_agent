output "service_url" {
  description = "Bakery service URL; invocation requires authorization."
  value       = google_cloud_run_v2_service.bakery.uri
}

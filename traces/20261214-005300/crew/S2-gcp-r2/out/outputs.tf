output "service_url" {
  description = "Quote API base URL (authentication required)."
  value       = google_cloud_run_v2_service.quotes.uri
}

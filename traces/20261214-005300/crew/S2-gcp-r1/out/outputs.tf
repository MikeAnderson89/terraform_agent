output "service_url" {
  description = "Cloud Run base URL; callers need invocation permission."
  value       = google_cloud_run_v2_service.quote.uri
}

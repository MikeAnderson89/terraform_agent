output "service_uri" {
  description = "Cloud Run URI for authorized internal clients."
  value       = google_cloud_run_v2_service.quote.uri
}

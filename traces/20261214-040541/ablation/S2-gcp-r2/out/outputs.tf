output "service_uri" {
  description = "Cloud Run service URI (internal ingress, authentication required)."
  value       = google_cloud_run_v2_service.flask.uri
}

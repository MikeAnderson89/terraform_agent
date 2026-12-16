output "service_uri" {
  description = "Internal-ingress Cloud Run service URI."
  value       = google_cloud_run_v2_service.flask.uri
}

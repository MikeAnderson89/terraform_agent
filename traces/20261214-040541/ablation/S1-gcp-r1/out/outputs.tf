output "service_uri" {
  description = "URI for authorized callers on an allowed ingress path."
  value       = google_cloud_run_v2_service.app.uri
}

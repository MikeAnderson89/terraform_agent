output "service_uri" {
  description = "HTTPS endpoint of the IAM-protected site."
  value       = google_cloud_run_v2_service.site.uri
}

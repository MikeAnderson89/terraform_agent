output "service_uri" {
  description = "URL of the IAM-protected Flask service."
  value       = google_cloud_run_v2_service.web.uri
}

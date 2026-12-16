output "service_uri" {
  description = "Cloud Run URI; ingress and IAM restrictions still apply."
  value       = google_cloud_run_v2_service.site.uri
}

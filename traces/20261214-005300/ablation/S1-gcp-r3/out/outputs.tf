output "service_uri" {
  description = "Cloud Run URI; ingress and IAM restrictions apply."
  value       = google_cloud_run_v2_service.site.uri
}

output "runtime_identity" {
  description = "Dedicated service account email."
  value       = google_service_account.site.email
}

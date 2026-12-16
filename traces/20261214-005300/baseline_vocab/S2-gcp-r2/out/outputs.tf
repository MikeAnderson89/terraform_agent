output "service_url" {
  description = "HTTPS endpoint; callers need Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_identity" {
  description = "Dedicated service account used by the web process."
  value       = google_service_account.web.email
}

output "database_instance" {
  description = "Cloud SQL instance name for administration."
  value       = google_sql_database_instance.app.name
}

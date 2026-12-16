output "service_url" {
  description = "HTTPS endpoint; calling it requires Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "database_instance" {
  description = "Cloud SQL instance name for database administration."
  value       = google_sql_database_instance.app.name
}

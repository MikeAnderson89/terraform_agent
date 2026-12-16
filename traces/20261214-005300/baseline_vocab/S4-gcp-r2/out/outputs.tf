output "service_uri" {
  description = "HTTPS endpoint; invocation requires Cloud Run IAM authorization."
  value       = google_cloud_run_v2_service.http.uri
}

output "runtime_identity" {
  description = "Service account used by the HTTP container."
  value       = google_service_account.run.email
}

output "database_instance" {
  description = "Cloud SQL instance connection name for database administration."
  value       = google_sql_database_instance.postgres.connection_name
}

output "database_name" {
  value = google_sql_database.app.name
}

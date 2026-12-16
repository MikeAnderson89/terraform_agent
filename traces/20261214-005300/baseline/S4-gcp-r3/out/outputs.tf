output "service_uri" {
  description = "HTTPS endpoint. Cloud Run invoker authorization is required."
  value       = google_cloud_run_v2_service.web.uri
}

output "database_name" {
  description = "PostgreSQL database for schema initialization."
  value       = google_sql_database.app.name
}

output "sql_instance" {
  description = "Cloud SQL instance connection name."
  value       = google_sql_database_instance.app.connection_name
}

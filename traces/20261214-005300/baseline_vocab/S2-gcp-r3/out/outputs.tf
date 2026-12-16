output "service_url" {
  description = "HTTPS endpoint; callers need Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "database_instance" {
  description = "Cloud SQL instance connection name."
  value       = google_sql_database_instance.postgres.connection_name
}

output "web_url" {
  description = "Public URL of the web service."
  value       = google_cloud_run_v2_service.web.uri
}

output "database_connection_name" {
  description = "Connection name of the Cloud SQL instance."
  value       = google_sql_database_instance.main.connection_name
}

output "service_url" {
  description = "Cloud Run HTTPS endpoint; invocation requires IAM authorization."
  value       = google_cloud_run_v2_service.web.uri
}

output "database_instance" {
  description = "Cloud SQL instance connection name for database administration."
  value       = google_sql_database_instance.postgres.connection_name
}

output "database_private_ip" {
  description = "Private address reachable from the application VPC."
  value       = google_sql_database_instance.postgres.private_ip_address
}

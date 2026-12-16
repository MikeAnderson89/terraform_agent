output "service_url" {
  description = "HTTPS endpoint; invocation requires Cloud Run invoker permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "service_account" {
  value = google_service_account.web.email
}

output "database_instance" {
  value = google_sql_database_instance.postgres.connection_name
}

output "database_name" {
  value = google_sql_database.app.name
}

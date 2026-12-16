output "service_url" {
  description = "HTTPS URL; requests require Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.web.uri
}

output "runtime_identity" {
  description = "Dedicated identity used by the web revision."
  value       = google_service_account.web.email
}

output "database_instance" {
  description = "Private PostgreSQL instance name."
  value       = google_sql_database_instance.app.name
}

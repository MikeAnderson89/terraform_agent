output "service_uri" {
  value = google_cloud_run_v2_service.app.uri
}

output "runtime_identity" {
  value = google_service_account.app.email
}

output "database_private_ip" {
  value = google_sql_database_instance.postgres.private_ip_address
}

output "database_name" {
  value = google_sql_database.guestbook.name
}

output "session_secret_id" {
  value = google_secret_manager_secret.session.id
}

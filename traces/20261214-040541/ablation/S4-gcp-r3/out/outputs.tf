output "service_uri" {
  value = google_cloud_run_v2_service.app.uri
}

output "database_private_ip" {
  value = google_sql_database_instance.db.private_ip_address
}

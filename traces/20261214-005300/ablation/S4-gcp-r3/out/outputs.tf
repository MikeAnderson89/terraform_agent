output "service_uri" {
  value = google_cloud_run_v2_service.guestbook.uri
}

output "database_private_ip" {
  value = google_sql_database_instance.postgres.private_ip_address
}

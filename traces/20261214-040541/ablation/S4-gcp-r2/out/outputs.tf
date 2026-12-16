output "service_uri" { value = google_cloud_run_v2_service.app.uri }
output "database_address" { value = google_sql_database_instance.pg.private_ip_address }

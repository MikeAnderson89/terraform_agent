output "service_uri" {
  value = google_cloud_run_v2_service.notes.uri
}

output "database_id" {
  value = google_firestore_database.notes.id
}

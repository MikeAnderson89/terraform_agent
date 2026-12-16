output "service_uri" {
  value = google_cloud_run_v2_service.notes.uri
}

output "runtime_email" {
  value = google_service_account.notes.email
}

output "database_id" {
  value = google_firestore_database.notes.id
}

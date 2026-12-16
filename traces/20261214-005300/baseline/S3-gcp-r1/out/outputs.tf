output "api_uri" {
  description = "HTTPS URI of the IAM-authenticated notes API."
  value       = google_cloud_run_v2_service.api.uri
}

output "database_id" {
  description = "Fully qualified ID of the notes database."
  value       = google_firestore_database.notes.id
}

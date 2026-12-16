output "api_uri" {
  description = "Cloud Run endpoint; invocation requires an authorized caller."
  value       = google_cloud_run_v2_service.notes_api.uri
}

output "database_id" {
  description = "Fully qualified Firestore database resource ID."
  value       = google_firestore_database.notes.id
}

output "runtime_service_account" {
  description = "Service account used by the notes API."
  value       = google_service_account.notes_api.email
}

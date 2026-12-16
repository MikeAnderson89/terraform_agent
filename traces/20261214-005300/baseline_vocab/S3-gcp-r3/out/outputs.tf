output "api_uri" {
  description = "Cloud Run endpoint; requests require Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.api.uri
}

output "runtime_identity" {
  description = "Service account used by the API to access Firestore."
  value       = google_service_account.api.email
}

output "database_id" {
  description = "Fully qualified Firestore database identifier."
  value       = google_firestore_database.notes.id
}

output "api_url" {
  description = "HTTPS endpoint; callers require Cloud Run invocation permission."
  value       = google_cloud_run_v2_service.api.uri
}

output "runtime_service_account" {
  description = "Identity used by the API to access Firestore."
  value       = google_service_account.api.email
}

output "database_id" {
  description = "Fully qualified Firestore database ID."
  value       = google_firestore_database.notes.id
}

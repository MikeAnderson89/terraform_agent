output "api_url" {
  description = "HTTPS endpoint of the IAM-authenticated notes API."
  value       = google_cloud_run_v2_service.api.uri
}

output "runtime_identity" {
  description = "Service account used by the notes API."
  value       = google_service_account.api.email
}

output "notes_database" {
  description = "Resource ID of the Firestore database for notes."
  value       = google_firestore_database.notes.id
}

output "api_uri" {
  description = "Cloud Run endpoint. Invocation requires Cloud Run invoker permission."
  value       = google_cloud_run_v2_service.api.uri
}

output "runtime_service_account" {
  description = "Keyless identity used by the API."
  value       = google_service_account.api.email
}

output "database_id" {
  description = "Firestore database ID to pass to the application client."
  value       = google_firestore_database.notes.name
}

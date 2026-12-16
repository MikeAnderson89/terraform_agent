resource "google_service_account" "notes" {
  account_id   = "notes-api-runtime"
  display_name = "Notes API runtime"
}

resource "google_firestore_database" "notes" {
  name                     = "(default)"
  location_id              = var.region
  type                     = "FIRESTORE_NATIVE"
  delete_protection_state  = "DELETE_PROTECTION_ENABLED"
  point_in_time_recovery_enablement = "POINT_IN_TIME_RECOVERY_ENABLED"
}

resource "google_cloud_run_v2_service" "notes" {
  name     = "notes-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.notes.email
    containers {
      image = var.image
      env {
        name  = "FIRESTORE_DATABASE_ID"
        value = google_firestore_database.notes.name
      }
    }
  }
}

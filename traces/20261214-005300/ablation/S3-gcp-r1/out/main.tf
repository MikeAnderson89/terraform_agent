resource "google_service_account" "api" {
  account_id   = "notes-api-runtime"
  display_name = "Notes API runtime"
}

resource "google_firestore_database" "notes" {
  project     = var.project_id
  name        = "notes"
  location_id = var.region
  type        = "FIRESTORE_NATIVE"
}

resource "google_cloud_run_v2_service" "api" {
  name     = "notes-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.api.email
    containers {
      image = var.image
      env {
        name  = "FIRESTORE_DATABASE_ID"
        value = google_firestore_database.notes.name
      }
    }
  }
}

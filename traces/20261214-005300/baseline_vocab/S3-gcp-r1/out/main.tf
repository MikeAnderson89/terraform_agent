resource "google_service_account" "api" {
  project      = var.project_id
  account_id   = "notes-api-runtime"
  display_name = "Notes API runtime"
}

resource "google_firestore_database" "notes" {
  project     = var.project_id
  name        = "notes"
  location_id = var.region
  type        = "FIRESTORE_NATIVE"
}

resource "google_project_iam_member" "notes_access" {
  project = var.project_id
  role    = "roles/datastore.user"
  member  = "serviceAccount:${google_service_account.api.email}"

  condition {
    title       = "notes_database_only"
    description = "Limit runtime document access to the notes database."
    expression  = "resource.name == 'projects/${var.project_id}/databases/${google_firestore_database.notes.name}'"
  }
}

resource "google_cloud_run_v2_service" "api" {
  project  = var.project_id
  name     = "notes-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.api.email

    containers {
      image = var.image

      ports {
        container_port = 8080
      }

      env {
        name  = "GOOGLE_CLOUD_PROJECT"
        value = var.project_id
      }

      env {
        name  = "FIRESTORE_DATABASE_ID"
        value = google_firestore_database.notes.name
      }
    }
  }

  depends_on = [google_project_iam_member.notes_access]
}

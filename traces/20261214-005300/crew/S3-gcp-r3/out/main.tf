resource "google_service_account" "api" {
  account_id   = "notes-api"
  display_name = "Notes API runtime"
}

resource "google_firestore_database" "notes" {
  name        = "notes"
  location_id = var.region
  type        = "FIRESTORE_NATIVE"
}

resource "google_project_iam_member" "notes_access" {
  project = var.project_id
  role    = "roles/datastore.user"
  member  = "serviceAccount:${google_service_account.api.email}"

  condition {
    title      = "NotesDatabaseOnly"
    expression = "resource.name == 'projects/${var.project_id}/databases/${google_firestore_database.notes.name}'"
  }
}

resource "google_cloud_run_v2_service" "api" {
  name     = "notes-api"
  location = var.region

  template {
    service_account = google_service_account.api.email
    containers {
      image = var.image
      ports {
        container_port = 8080
      }
      env {
        name  = "FIRESTORE_DATABASE_ID"
        value = google_firestore_database.notes.name
      }
    }
  }

  depends_on = [google_project_iam_member.notes_access]
}

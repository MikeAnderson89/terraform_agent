resource "google_project_service" "required" {
  for_each = toset([
    "firestore.googleapis.com",
    "iam.googleapis.com",
    "run.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_service_account" "notes_api" {
  project      = var.project_id
  account_id   = "notes-api-runtime"
  display_name = "Notes API runtime"

  depends_on = [google_project_service.required["iam.googleapis.com"]]
}

resource "google_firestore_database" "notes" {
  project     = var.project_id
  name        = "notes"
  location_id = var.region
  type        = "FIRESTORE_NATIVE"

  depends_on = [google_project_service.required["firestore.googleapis.com"]]
}

resource "google_project_iam_member" "notes_data_access" {
  project = var.project_id
  role    = "roles/datastore.user"
  member  = "serviceAccount:${google_service_account.notes_api.email}"

  condition {
    title       = "notes_database_only"
    description = "Limit document access to the API's named database."
    expression  = "resource.name == 'projects/${var.project_id}/databases/${google_firestore_database.notes.name}'"
  }
}

resource "google_cloud_run_v2_service" "notes_api" {
  project  = var.project_id
  name     = "notes-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.notes_api.email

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

  depends_on = [
    google_project_service.required["run.googleapis.com"],
    google_project_iam_member.notes_data_access,
  ]
}

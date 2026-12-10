terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_service_account" "app" {
  account_id   = "fixture-app"
  display_name = "Fixture app"
}

resource "google_project_iam_member" "app" {
  project = "fixture-project"
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.app.email}"
}

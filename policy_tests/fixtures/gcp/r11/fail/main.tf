terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_service_account" "app" {
  account_id   = "fixture-app"
  display_name = "Fixture app"
}

resource "google_service_account_key" "app" {
  service_account_id = google_service_account.app.name
}

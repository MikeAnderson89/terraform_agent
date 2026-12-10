terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_secret_manager_secret" "db_password" {
  secret_id = "fixture-db-password"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = "hunter2"
}

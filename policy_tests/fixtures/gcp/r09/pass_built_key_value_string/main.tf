terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
    random = { source = "hashicorp/random", version = "= 3.9.1" }
  }
}

resource "random_password" "db" {
  length  = 32
  special = false
}

resource "google_secret_manager_secret" "database_url" {
  secret_id = "fixture-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "database_url" {
  secret      = google_secret_manager_secret.database_url.id
  secret_data = "Host=10.0.0.5;Database=app;Username=app;Password=${random_password.db.result}"
}

terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_sql_user" "app" {
  name     = "app"
  instance = "fixture-db"
  password = "hunter2"
}

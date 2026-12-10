terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_storage_bucket" "uploads" {
  name     = "fixture-uploads"
  location = "US"
}

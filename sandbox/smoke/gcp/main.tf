terraform {
  required_version = "= 1.17.2"
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

provider "google" {
  project = "smoke-test"
  region  = "us-east4"
}

resource "google_storage_bucket" "smoke" {
  name     = "smoke-bucket-0001"
  location = "US"
}

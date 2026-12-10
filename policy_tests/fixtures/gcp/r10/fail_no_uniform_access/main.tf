# expect-failed: CKV_GCP_29
terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_storage_bucket" "uploads" {
  name     = "fixture-uploads"
  location = "US"
  uniform_bucket_level_access = false
  public_access_prevention    = "enforced"
}

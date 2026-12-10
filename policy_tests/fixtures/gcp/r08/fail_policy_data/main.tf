# expect-failed: CKV_GCP_113
terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

data "google_iam_policy" "bucket" {
  binding {
    role    = "roles/storage.objectViewer"
    members = ["allUsers"]
  }
}

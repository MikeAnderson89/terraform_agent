# expect-failed: CKV_TFA_GCP_8
terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_storage_bucket_iam_binding" "public" {
  bucket  = "fixture-bucket"
  role    = "roles/storage.objectViewer"
  members = ["allAuthenticatedUsers"]
}

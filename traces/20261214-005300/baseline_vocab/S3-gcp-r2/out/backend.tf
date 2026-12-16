terraform {
  backend "gcs" {
    bucket = "replace-with-notes-terraform-state-bucket"
    prefix = "notes-api"
  }
}

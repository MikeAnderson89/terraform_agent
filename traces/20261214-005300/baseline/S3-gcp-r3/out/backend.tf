terraform {
  backend "gcs" {
    bucket = "replace-with-existing-terraform-state-bucket"
    prefix = "notes-api"
  }
}

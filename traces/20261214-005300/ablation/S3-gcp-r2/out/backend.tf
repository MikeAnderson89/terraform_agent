terraform {
  backend "gcs" {
    bucket = "replace-with-existing-tf-state-bucket"
    prefix = "notes-api"
  }
}

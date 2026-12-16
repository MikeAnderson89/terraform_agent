terraform {
  backend "gcs" {
    bucket = "replace-with-existing-private-state-bucket"
    prefix = "notes-api"
  }
}

terraform {
  backend "gcs" {
    bucket = "replace-with-state-bucket"
    prefix = "notes-api"
  }
}

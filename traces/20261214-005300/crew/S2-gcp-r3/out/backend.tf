terraform {
  backend "gcs" {
    bucket = "replace-with-existing-state-bucket"
    prefix = "quote-api"
  }
}

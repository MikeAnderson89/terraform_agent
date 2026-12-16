terraform {
  backend "gcs" {
    bucket = "replace-with-existing-private-state-bucket"
    prefix = "flask-postgres"
  }
}

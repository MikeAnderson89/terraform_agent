terraform {
  backend "gcs" {
    bucket = "replace-with-existing-private-tfstate-bucket"
    prefix = "flask-postgres"
  }
}

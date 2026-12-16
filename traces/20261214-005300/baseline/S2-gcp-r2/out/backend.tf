terraform {
  backend "gcs" {
    bucket = "replace-with-secure-terraform-state-bucket"
    prefix = "flask-postgres"
  }
}

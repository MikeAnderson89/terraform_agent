terraform {
  backend "gcs" {
    bucket = "replace-with-terraform-state-bucket"
    prefix = "bakery-site"
  }
}

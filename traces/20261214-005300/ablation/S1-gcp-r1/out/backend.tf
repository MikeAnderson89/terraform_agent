terraform {
  backend "gcs" {
    bucket = "replace-with-terraform-state-bucket"
    prefix = "harbor-lane/site"
  }
}

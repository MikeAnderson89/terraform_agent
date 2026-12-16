terraform {
  backend "gcs" {
    bucket = "replace-with-existing-tfstate-bucket"
    prefix = "harbor-lane-bakery"
  }
}

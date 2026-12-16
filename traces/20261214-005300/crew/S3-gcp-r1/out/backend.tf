terraform {
  backend "gcs" {
    prefix = "notes/terraform"
  }
}

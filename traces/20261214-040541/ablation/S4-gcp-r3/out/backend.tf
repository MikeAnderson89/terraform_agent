terraform {
  backend "gcs" {
    bucket = "replace-with-private-terraform-state-bucket"
    prefix = "guestbook"
  }
}

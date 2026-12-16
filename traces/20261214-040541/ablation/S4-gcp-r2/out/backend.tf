terraform {
  backend "gcs" {
    bucket = "replace-with-private-state-bucket"
    prefix = "guestbook"
  }
}

terraform {
  backend "gcs" {
    bucket = "replace-with-guestbook-state-bucket"
    prefix = "guestbook"
  }
}

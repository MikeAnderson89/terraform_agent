terraform {
  backend "gcs" {
    bucket = "replace-with-private-tfstate-bucket"
    prefix = "guestbook"
  }
}

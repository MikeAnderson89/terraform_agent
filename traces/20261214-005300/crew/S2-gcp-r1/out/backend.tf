terraform {
  backend "gcs" {
    bucket = "example-quote-terraform-state"
    prefix = "quote-api"
  }
}

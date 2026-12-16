# State lives in a bucket created outside this repo. Replace the name before the first init.
terraform {
  backend "gcs" {
    bucket = "replace-with-state-bucket"
    prefix = "fixture-app"
  }
}

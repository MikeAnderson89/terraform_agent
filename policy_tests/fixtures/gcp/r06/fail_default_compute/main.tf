terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_service_account" "app" {
  account_id   = "fixture-app"
  display_name = "Fixture app"
}

resource "google_cloud_run_v2_service" "api" {
  name     = "fixture-api"
  location = "us-east4"
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = "123456789012-compute@developer.gserviceaccount.com"
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"
    }
  }
}

resource "google_cloud_run_v2_job" "worker" {
  name     = "fixture-worker"
  location = "us-east4"

  template {
    template {
      service_account = "123456789012-compute@developer.gserviceaccount.com"
      containers {
        image = "us-docker.pkg.dev/cloudrun/container/job"
      }
    }
  }
}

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
    service_account = google_service_account.app.email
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
      service_account = google_service_account.app.email
      containers {
        image = "us-docker.pkg.dev/cloudrun/container/job"
      }
    }
  }
}

resource "google_cloud_run_v2_service_iam_member" "invoker" {
  project  = google_cloud_run_v2_service.api.project
  location = google_cloud_run_v2_service.api.location
  name     = google_cloud_run_v2_service.api.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.app.email}"
}

data "google_iam_policy" "bucket" {
  binding {
    role    = "roles/storage.objectViewer"
    members = ["serviceAccount:${google_service_account.app.email}"]
  }
}

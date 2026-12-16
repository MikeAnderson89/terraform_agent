locals {
  service_name = "flask-web-${var.environment}"
}

resource "google_service_account" "web" {
  account_id   = local.service_name
  display_name = "Flask web runtime (${var.environment})"
}

resource "google_cloud_run_v2_service" "web" {
  name     = local.service_name
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.web.email

    containers {
      image   = var.container_image
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]

      ports {
        container_port = 8080
      }
    }
  }
}

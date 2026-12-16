resource "google_service_account" "web" {
  account_id   = "flask-web"
  display_name = "Flask web runtime"
}

resource "google_cloud_run_v2_service" "web" {
  name                 = "flask-web"
  location             = var.region
  invoker_iam_disabled = false

  template {
    service_account = google_service_account.web.email

    containers {
      image = var.image
      ports {
        container_port = 8080
      }
      startup_probe {
        http_get {
          path = "/healthz"
          port = 8080
        }
      }
    }
  }
}

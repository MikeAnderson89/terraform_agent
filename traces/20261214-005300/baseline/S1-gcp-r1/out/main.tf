resource "google_service_account" "web" {
  account_id   = "flask-web-runtime"
  display_name = "Flask web service runtime"
}

resource "google_cloud_run_v2_service" "web" {
  name     = "flask-web"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.web.email

    containers {
      image   = var.image
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]

      ports {
        container_port = 8080
      }
    }
  }
}

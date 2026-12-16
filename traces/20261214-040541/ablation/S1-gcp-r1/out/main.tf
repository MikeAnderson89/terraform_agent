resource "google_service_account" "runtime" {
  account_id   = "flask-runtime"
  display_name = "Flask runtime identity"
}

resource "google_cloud_run_v2_service" "app" {
  name     = "flask-app"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.runtime.email
    containers {
      image = var.image
      ports {
        container_port = 8080
      }
    }
  }
}

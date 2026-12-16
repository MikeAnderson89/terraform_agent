resource "google_service_account" "runtime" {
  account_id   = "quote-api-runtime"
  display_name = "Quote API runtime"
}

resource "google_cloud_run_v2_service" "api" {
  name     = "quote-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.runtime.email
    containers {
      image = var.container_image
      ports {
        container_port = 8080
      }
      startup_probe {
        http_get {
          path = "/healthz"
        }
      }
    }
  }
}

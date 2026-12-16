resource "google_service_account" "quote" {
  account_id   = "quote-api-runtime"
  display_name = "Quote API runtime"
}

resource "google_cloud_run_v2_service" "quote" {
  name     = "quote-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.quote.email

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

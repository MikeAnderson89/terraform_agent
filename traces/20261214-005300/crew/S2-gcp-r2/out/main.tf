resource "google_service_account" "quotes" {
  account_id   = "quote-api-runtime"
  display_name = "Quote API runtime"
}

resource "google_cloud_run_v2_service" "quotes" {
  name     = "quote-api"
  location = var.region

  template {
    service_account = google_service_account.quotes.email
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

resource "google_service_account" "bakery" {
  account_id   = "bakery-web"
  display_name = "Bakery web runtime"
}

resource "google_cloud_run_v2_service" "bakery" {
  name     = "bakery-web"
  location = var.region

  template {
    service_account = google_service_account.bakery.email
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

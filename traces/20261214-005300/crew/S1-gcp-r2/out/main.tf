resource "google_service_account" "site" {
  account_id   = "harbor-lane-site"
  display_name = "Harbor Lane site runtime"
}

resource "google_cloud_run_v2_service" "site" {
  name     = "harbor-lane-site"
  location = var.region

  template {
    service_account = google_service_account.site.email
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

resource "google_service_account" "web" {
  account_id   = "harbor-lane-web"
  display_name = "Harbor Lane web runtime"
}

resource "google_cloud_run_v2_service" "web" {
  name     = "harbor-lane-web"
  location = var.region

  template {
    service_account = google_service_account.web.email
    containers {
      image = var.image
      ports {
        container_port = 8080
      }
    }
  }
}

resource "google_service_account" "site" {
  account_id   = "harbor-lane-site"
  display_name = "Harbor Lane site runtime"
}

resource "google_cloud_run_v2_service" "site" {
  name     = "harbor-lane-site"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.site.email
    containers {
      image = var.image
      ports {
        container_port = 8080
      }
    }
  }
}

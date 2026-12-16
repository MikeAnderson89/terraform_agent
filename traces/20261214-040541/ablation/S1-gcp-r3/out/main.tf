resource "google_service_account" "site" {
  account_id   = "bakery-site"
  display_name = "Bakery site runtime"
}

resource "google_cloud_run_v2_service" "site" {
  name     = "bakery-site"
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

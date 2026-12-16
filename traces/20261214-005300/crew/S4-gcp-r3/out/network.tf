resource "google_compute_network" "app" {
  name                    = "guestbook"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "run" {
  name          = "guestbook-run"
  region        = var.region
  network       = google_compute_network.app.id
  ip_cidr_range = "10.40.0.0/24"
}

resource "google_compute_global_address" "sql" {
  name          = "guestbook-sql-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.app.id
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.app.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql.name]
}

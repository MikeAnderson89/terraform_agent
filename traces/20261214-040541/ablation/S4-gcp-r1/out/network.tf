resource "google_compute_network" "app" {
  name                    = "guestbook"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "run" {
  name          = "guestbook-run"
  network       = google_compute_network.app.id
  ip_cidr_range = "10.40.0.0/24"
  region        = var.region
}

resource "google_compute_global_address" "sql" {
  name          = "guestbook-sql-range"
  network       = google_compute_network.app.id
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.app.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql.name]
}

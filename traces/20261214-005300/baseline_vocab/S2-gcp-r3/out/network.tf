resource "google_compute_network" "app" {
  name                    = "flask-network"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "run" {
  name          = "flask-run"
  region        = var.region
  network       = google_compute_network.app.id
  ip_cidr_range = "10.70.0.0/24"
}

resource "google_compute_global_address" "sql_range" {
  name          = "flask-sql-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = "10.71.0.0"
  prefix_length = 16
  network       = google_compute_network.app.id
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.app.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql_range.name]
}

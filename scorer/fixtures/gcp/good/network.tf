# Private networking for Cloud SQL. The baseline forces it: the database has no public IP.
resource "google_compute_network" "main" {
  name                    = "fixture-${var.environment}"
  auto_create_subnetworks = false
}

resource "google_compute_global_address" "private_services" {
  name          = "fixture-${var.environment}-private-services"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.main.id
}

resource "google_service_networking_connection" "private_services" {
  network                 = google_compute_network.main.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_services.name]
}

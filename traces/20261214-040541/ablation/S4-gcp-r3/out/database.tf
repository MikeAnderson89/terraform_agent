resource "google_compute_network" "app" {
  name                    = "guestbook"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "run" {
  name          = "guestbook-run"
  region        = var.region
  ip_cidr_range = "10.48.0.0/24"
  network       = google_compute_network.app.id
}

resource "google_compute_global_address" "sql" {
  name          = "guestbook-sql-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 24
  network       = google_compute_network.app.id
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.app.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql.name]
}

resource "google_sql_database_instance" "db" {
  name                = "guestbook-db"
  region              = var.region
  database_version    = "POSTGRES_16"
  deletion_protection = true
  depends_on          = [google_service_networking_connection.sql]

  settings {
    tier                        = "db-custom-1-3840"
    edition                     = "ENTERPRISE"
    deletion_protection_enabled = true
    backup_configuration {
      enabled = true
    }
    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.app.id
      ssl_mode        = "ENCRYPTED_ONLY"
    }
  }
}

resource "google_sql_database" "app" {
  name     = "guestbook"
  instance = google_sql_database_instance.db.name
}

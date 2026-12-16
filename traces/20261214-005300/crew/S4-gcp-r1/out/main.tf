resource "google_compute_network" "app" {
  name                    = "guestbook"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "run" {
  name          = "guestbook-run"
  network       = google_compute_network.app.id
  ip_cidr_range = "10.80.0.0/24"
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

resource "google_sql_database_instance" "db" {
  name                = "guestbook-postgres"
  database_version    = "POSTGRES_16"
  region              = var.region
  deletion_protection = true
  depends_on          = [google_service_networking_connection.sql]

  settings {
    edition                     = "ENTERPRISE"
    tier                        = "db-custom-1-3840"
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

resource "google_service_account" "run" {
  account_id   = "guestbook-runtime"
  display_name = "Guestbook HTTP runtime"
}

resource "google_secret_manager_secret" "env" {
  for_each  = toset(["SESSION_SECRET", "DATABASE_URL"])
  secret_id = each.key
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_iam_member" "read" {
  for_each  = google_secret_manager_secret.env
  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_cloud_run_v2_service" "app" {
  name     = "guestbook"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.run.email
    vpc_access {
      egress = "PRIVATE_RANGES_ONLY"
      network_interfaces {
        network    = google_compute_network.app.name
        subnetwork = google_compute_subnetwork.run.name
      }
    }
    containers {
      image = var.image
      ports {
        container_port = 8080
      }
      dynamic "env" {
        for_each = google_secret_manager_secret.env
        content {
          name = env.key
          value_source {
            secret_key_ref {
              secret  = env.value.secret_id
              version = "latest"
            }
          }
        }
      }
    }
  }
  depends_on = [google_secret_manager_secret_iam_member.read, google_sql_database.app]
}

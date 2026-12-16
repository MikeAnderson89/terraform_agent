resource "google_service_account" "run" {
  account_id   = "guestbook-run"
  display_name = "Guestbook runtime"
}

resource "google_sql_database_instance" "postgres" {
  name                = "guestbook-postgres"
  database_version    = "POSTGRES_16"
  region              = var.region
  deletion_protection = true

  settings {
    edition                     = "ENTERPRISE"
    tier                        = "db-custom-1-3840"
    deletion_protection_enabled = true
    backup_configuration {
      enabled = true
    }
    ip_configuration {
      ipv4_enabled    = false
      private_network = "projects/${var.project_id}/global/networks/${var.network}"
      ssl_mode        = "ENCRYPTED_ONLY"
    }
  }
}

resource "google_sql_database" "guestbook" {
  name     = "guestbook"
  instance = google_sql_database_instance.postgres.name
}

resource "google_secret_manager_secret" "session" {
  secret_id = "guestbook-session"
  replication {
    auto {}
  }
}

resource "google_cloud_run_v2_service" "guestbook" {
  name     = "guestbook"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.run.email
    vpc_access {
      egress = "PRIVATE_RANGES_ONLY"
      network_interfaces {
        network    = var.network
        subnetwork = var.subnet
      }
    }
    containers {
      image = var.image
      env {
        name = "SESSION_SECRET"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.session.secret_id
            version = "latest"
          }
        }
      }
      env {
        name = "DATABASE_URL"
        value_source {
          secret_key_ref {
            secret  = "guestbook-database-url"
            version = "latest"
          }
        }
      }
    }
  }
}

resource "google_sql_database_instance" "postgres" {
  name                = "${local.name}-pg"
  region              = var.region
  database_version    = "POSTGRES_16"
  deletion_protection = true

  settings {
    edition                     = "ENTERPRISE"
    tier                        = "db-custom-1-3840"
    deletion_protection_enabled = true

    backup_configuration {
      enabled                        = true
      point_in_time_recovery_enabled = true
    }

    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.app.id
      ssl_mode        = "ENCRYPTED_ONLY"
    }
  }

  depends_on = [google_service_networking_connection.sql]
}

resource "google_sql_database" "app" {
  name     = "app"
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_user" "app" {
  name                = "flask_app"
  instance            = google_sql_database_instance.postgres.name
  password_wo         = var.db_password
  password_wo_version = var.credential_revision
}

resource "google_secret_manager_secret" "dsn" {
  secret_id = "${local.name}-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "dsn" {
  secret                 = google_secret_manager_secret.dsn.id
  secret_data_wo         = "postgresql://${google_sql_user.app.name}:${var.db_password}@${google_sql_database_instance.postgres.private_ip_address}:5432/${google_sql_database.app.name}?sslmode=require"
  secret_data_wo_version = var.credential_revision
}

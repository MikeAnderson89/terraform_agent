resource "google_sql_database_instance" "postgres" {
  name                = "flask-postgres"
  region              = var.region
  database_version    = "POSTGRES_16"
  deletion_protection = true

  settings {
    tier                        = "db-custom-1-3840"
    edition                     = "ENTERPRISE"
    deletion_protection_enabled = true

    backup_configuration {
      enabled = true
    }

    ip_configuration {
      ipv4_enabled       = false
      private_network    = google_compute_network.app.id
      allocated_ip_range = google_compute_global_address.sql_range.name
      ssl_mode           = "ENCRYPTED_ONLY"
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

resource "google_secret_manager_secret" "database_url" {
  secret_id = "flask-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "database_url" {
  secret                 = google_secret_manager_secret.database_url.id
  secret_data_wo         = "postgresql://${google_sql_user.app.name}:${var.db_password}@${google_sql_database_instance.postgres.private_ip_address}:5432/${google_sql_database.app.name}?sslmode=require"
  secret_data_wo_version = var.credential_revision

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_sql_database_instance" "app" {
  name                = "flask-postgres"
  region              = var.region
  database_version    = "POSTGRES_16"
  deletion_protection = true

  settings {
    tier                        = "db-custom-1-3840"
    edition                     = "ENTERPRISE"
    deletion_protection_enabled = true

    backup_configuration {
      enabled                        = true
      point_in_time_recovery_enabled = true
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
  instance = google_sql_database_instance.app.name
}

resource "random_password" "db" {
  length  = 40
  special = false
}

resource "google_sql_user" "app" {
  name     = "flask_app"
  instance = google_sql_database_instance.app.name
  password = random_password.db.result
}

resource "google_secret_manager_secret" "db_url" {
  secret_id = "flask-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "db_url" {
  secret = google_secret_manager_secret.db_url.id
  secret_data = format(
    "postgresql://%s:%s@%s:5432/%s?sslmode=require",
    google_sql_user.app.name,
    random_password.db.result,
    google_sql_database_instance.app.private_ip_address,
    google_sql_database.app.name
  )
}

resource "google_sql_database_instance" "postgres" {
  name                = "flask-postgres"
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
  password_wo         = var.database_password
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
  secret_data_wo_version = var.credential_revision
  secret_data_wo = format(
    "postgresql+psycopg2://%s:%s@%s:5432/%s?sslmode=require",
    google_sql_user.app.name,
    replace(urlencode(var.database_password), "+", "%20"),
    google_sql_database_instance.postgres.private_ip_address,
    google_sql_database.app.name
  )
}

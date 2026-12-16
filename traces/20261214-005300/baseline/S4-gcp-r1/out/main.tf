resource "google_compute_network" "app" {
  name                    = "flask-network"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "run" {
  name          = "flask-run"
  region        = var.region
  network       = google_compute_network.app.id
  ip_cidr_range = "10.80.0.0/24"
}

resource "google_compute_global_address" "sql_range" {
  name          = "flask-sql-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 24
  network       = google_compute_network.app.id

  depends_on = [google_compute_subnetwork.run]
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.app.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql_range.name]
}

resource "google_sql_database_instance" "app" {
  name                = "flask-postgres"
  region              = var.region
  database_version    = "POSTGRES_16"
  deletion_protection = true

  settings {
    edition                     = "ENTERPRISE"
    tier                        = "db-f1-micro"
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
  instance = google_sql_database_instance.app.name
}

resource "google_sql_user" "app" {
  name                = "flask_app"
  instance            = google_sql_database_instance.app.name
  password_wo         = var.db_password
  password_wo_version = var.credential_revision
}

resource "google_service_account" "web" {
  account_id   = "flask-web"
  display_name = "Flask web runtime"
}

resource "google_secret_manager_secret" "dsn" {
  secret_id = "flask-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "dsn" {
  secret                 = google_secret_manager_secret.dsn.id
  secret_data_wo         = "postgresql://${google_sql_user.app.name}:${replace(urlencode(var.db_password), "+", "%20")}@${google_sql_database_instance.app.private_ip_address}:5432/${google_sql_database.app.name}?sslmode=require"
  secret_data_wo_version = var.credential_revision
}

resource "google_secret_manager_secret_iam_member" "web" {
  secret_id = google_secret_manager_secret.dsn.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.web.email}"
}

resource "google_cloud_run_v2_service" "web" {
  name     = "flask-web"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.web.email

    vpc_access {
      egress = "PRIVATE_RANGES_ONLY"

      network_interfaces {
        network    = google_compute_network.app.name
        subnetwork = google_compute_subnetwork.run.name
      }
    }

    containers {
      image   = var.image
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]

      ports {
        container_port = 8080
      }

      env {
        name = var.dsn_env_name

        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.dsn.secret_id
            version = google_secret_manager_secret_version.dsn.version
          }
        }
      }
    }
  }

  depends_on = [google_secret_manager_secret_iam_member.web]
}

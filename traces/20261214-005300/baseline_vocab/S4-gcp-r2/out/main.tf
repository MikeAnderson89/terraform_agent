resource "google_project_service" "api" {
  for_each = toset([
    "compute.googleapis.com",
    "iam.googleapis.com",
    "run.googleapis.com",
    "secretmanager.googleapis.com",
    "servicenetworking.googleapis.com",
    "sqladmin.googleapis.com",
  ])

  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}

resource "google_compute_network" "app" {
  name                    = "flask-network"
  auto_create_subnetworks = false

  depends_on = [google_project_service.api]
}

resource "google_compute_subnetwork" "run" {
  name          = "flask-runtime"
  region        = var.region
  network       = google_compute_network.app.id
  ip_cidr_range = "10.42.0.0/24"
}

resource "google_compute_global_address" "sql_range" {
  name          = "flask-private-services"
  address_type  = "INTERNAL"
  purpose       = "VPC_PEERING"
  prefix_length = 16
  network       = google_compute_network.app.id
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.app.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql_range.name]
}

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
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_user" "app" {
  name                = "flask_app"
  instance            = google_sql_database_instance.postgres.name
  password_wo         = var.db_password
  password_wo_version = var.credential_revision
}

resource "google_service_account" "run" {
  account_id   = "flask-runtime"
  display_name = "Flask HTTP service"

  depends_on = [google_project_service.api]
}

resource "google_secret_manager_secret" "database_url" {
  secret_id = "flask-database-url"

  replication {
    auto {}
  }

  depends_on = [google_project_service.api]
}

resource "google_secret_manager_secret_version" "database_url" {
  secret                 = google_secret_manager_secret.database_url.id
  secret_data_wo_version = var.credential_revision
  secret_data_wo = format(
    "postgresql://%s:%s@%s:5432/%s?sslmode=require",
    google_sql_user.app.name,
    replace(urlencode(var.db_password), "+", "%20"),
    google_sql_database_instance.postgres.private_ip_address,
    google_sql_database.app.name,
  )
}

resource "google_secret_manager_secret_iam_member" "runtime_read" {
  secret_id = google_secret_manager_secret.database_url.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.run.email}"
}

resource "google_cloud_run_v2_service" "http" {
  name     = "flask-api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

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
      image   = var.image
      command = ["gunicorn"]
      args    = ["--bind", "0.0.0.0:8080", "app:app"]

      ports {
        container_port = 8080
      }

      env {
        name = var.database_url_env
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.database_url.secret_id
            version = google_secret_manager_secret_version.database_url.version
          }
        }
      }
    }
  }

  depends_on = [google_secret_manager_secret_iam_member.runtime_read]
}

terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
    random = { source = "hashicorp/random", version = "= 3.9.1" }
  }
}

resource "google_secret_manager_secret" "db_password" {
  secret_id = "fixture-db-password"

  replication {
    auto {}
  }
}

resource "google_service_account" "app" {
  account_id   = "fixture-app"
  display_name = "Fixture app"
}

resource "google_cloud_run_v2_service" "api" {
  name     = "fixture-api"
  location = "us-east4"
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.app.email
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      env {
        name  = "LOG_LEVEL"
        value = "info"
      }

      env {
        name  = "DB_PASSWORD_SECRET_NAME"
        value = "fixture-db-password"
      }

      env {
        name = "DB_PASSWORD"

        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.db_password.secret_id
            version = "latest"
          }
        }
      }
    }
  }
}

resource "google_cloud_run_v2_job" "worker" {
  name     = "fixture-worker"
  location = "us-east4"

  template {
    template {
      service_account = google_service_account.app.email
      containers {
        image = "us-docker.pkg.dev/cloudrun/container/job"
      }
    }
  }
}

resource "random_password" "db" {
  length  = 32
  special = false
}

variable "admin_password" {
  type      = string
  sensitive = true
}

resource "google_sql_user" "app" {
  name     = "app"
  instance = "fixture-db"
  password = random_password.db.result
}

resource "google_sql_user" "admin" {
  name     = "admin"
  instance = "fixture-db"
  password = var.admin_password
}

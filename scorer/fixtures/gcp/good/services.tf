# The one public entry point.
resource "google_cloud_run_v2_service" "web" {
  name     = "fixture-web-${var.environment}"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.web.email

    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      env {
        name  = "API_URL"
        value = google_cloud_run_v2_service.api.uri
      }
    }
  }
}

resource "google_cloud_run_v2_service" "api" {
  name     = "fixture-api-${var.environment}"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_INTERNAL_ONLY"

  template {
    service_account = google_service_account.api.email

    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      env {
        name  = "DB_NAME"
        value = google_sql_database.app.name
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
  name     = "fixture-worker-${var.environment}"
  location = var.region

  template {
    template {
      service_account = google_service_account.worker.email

      containers {
        image = "us-docker.pkg.dev/cloudrun/container/job"
      }
    }
  }
}

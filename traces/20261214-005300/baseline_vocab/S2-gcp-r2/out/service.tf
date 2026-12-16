resource "google_service_account" "web" {
  account_id   = "flask-web-runtime"
  display_name = "Flask HTTP service runtime"
}

resource "google_secret_manager_secret_iam_member" "web_reads_db_url" {
  secret_id = google_secret_manager_secret.db_url.id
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
        name = var.db_url_env_name
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.db_url.secret_id
            version = google_secret_manager_secret_version.db_url.version
          }
        }
      }
    }
  }

  depends_on = [google_secret_manager_secret_iam_member.web_reads_db_url]
}

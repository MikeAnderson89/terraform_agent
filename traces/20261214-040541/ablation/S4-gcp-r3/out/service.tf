resource "google_service_account" "app" {
  account_id   = "guestbook-runtime"
  display_name = "Guestbook runtime"
}

locals {
  secret_names = toset(["DATABASE_URL", "SESSION_SECRET"])
}

resource "google_secret_manager_secret" "app" {
  for_each  = local.secret_names
  secret_id = each.key
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_iam_member" "reader" {
  for_each  = google_secret_manager_secret.app
  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.app.email}"
}

resource "google_cloud_run_v2_service" "app" {
  name       = "guestbook"
  location   = var.region
  ingress    = "INGRESS_TRAFFIC_INTERNAL_ONLY"
  depends_on = [google_secret_manager_secret_iam_member.reader, google_sql_database.app]

  template {
    service_account = google_service_account.app.email
    vpc_access {
      egress = "PRIVATE_RANGES_ONLY"
      network_interfaces {
        network    = google_compute_network.app.name
        subnetwork = google_compute_subnetwork.run.name
      }
    }
    containers {
      image = var.image
      dynamic "env" {
        for_each = google_secret_manager_secret.app
        content {
          name = env.key
          value_source {
            secret_key_ref {
              secret  = env.value.secret_id
              version = "1"
            }
          }
        }
      }
    }
  }
}

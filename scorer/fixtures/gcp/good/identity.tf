resource "google_service_account" "web" {
  account_id   = "fixture-web-${var.environment}"
  display_name = "Web service"
}

resource "google_service_account" "api" {
  account_id   = "fixture-api-${var.environment}"
  display_name = "API service"
}

resource "google_service_account" "worker" {
  account_id   = "fixture-worker-${var.environment}"
  display_name = "Worker job"
}

resource "google_project_iam_member" "api_sql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.api.email}"
}

terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
    random = { source = "hashicorp/random", version = "= 3.9.1" }
  }
}

resource "random_password" "db" {
  length  = 32
  special = false
}

resource "google_secret_manager_secret" "database_url" {
  secret_id = "fixture-database-url"

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "database_url" {
  secret      = google_secret_manager_secret.database_url.id
  secret_data = "postgresql://${var.db_user}:${replace(urlencode(var.db_password), "+", "%20")}@${var.db_host}:5432/${var.db_name}?sslmode=require"
}

variable "db_user" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_host" {
  type = string
}

variable "db_name" {
  type = string
}

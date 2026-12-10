terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

variable "db_password" {
  type    = string
  default = "hunter2"
}

resource "google_sql_user" "app" {
  name     = "app"
  instance = "fixture-db"
  password = var.db_password
}

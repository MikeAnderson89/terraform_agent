terraform {
  required_providers {
    google = { source = "hashicorp/google", version = "= 8.10.0" }
  }
}

resource "google_sql_database_instance" "db" {
  name             = "fixture-db"
  database_version = "POSTGRES_16"
  region           = "us-east4"
  deletion_protection = true

  settings {
    tier = "db-custom-1-3840"

    ip_configuration {
      ipv4_enabled    = false
      private_network = "projects/fixture/global/networks/fixture"
      ssl_mode        = "TRUSTED_CLIENT_CERTIFICATE_REQUIRED"
    }

    backup_configuration {
      enabled = true
    }
  }
}

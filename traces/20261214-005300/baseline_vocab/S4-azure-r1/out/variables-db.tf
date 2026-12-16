variable "db_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Separate PostgreSQL server administrator credential supplied by the deployment secret manager, not exposed to the app."
}

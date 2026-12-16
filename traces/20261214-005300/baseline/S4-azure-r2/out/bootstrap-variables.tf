variable "bootstrap_db_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Separate strong break-glass password for the PostgreSQL server administrator; never exposed to the app."
}

variable "bootstrap_credential_revision" {
  type        = number
  default     = 1
  description = "Increment when rotating the write-only server administrator password."
}

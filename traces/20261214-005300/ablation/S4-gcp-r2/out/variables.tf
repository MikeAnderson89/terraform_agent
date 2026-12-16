variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Published guestbook image URI."
}

variable "network" {
  type        = string
  description = "VPC name in this project, configured for private services access."
}

variable "subnet" {
  type        = string
  description = "Subnet name in the service region for direct VPC egress."
}

variable "database_url_secret" {
  type        = string
  description = "ID of the externally populated DATABASE_URL secret in this project."
}

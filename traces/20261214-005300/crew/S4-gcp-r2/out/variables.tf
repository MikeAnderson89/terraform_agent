variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  type        = string
  description = "Published guestbook container image; use a digest for deployments."
}

variable "network" {
  type        = string
  description = "Name of the project VPC with private services access."
  default     = "workloads"
}

variable "subnet" {
  type        = string
  description = "Name of the regional subnet for Direct VPC egress."
  default     = "run-workloads"
}

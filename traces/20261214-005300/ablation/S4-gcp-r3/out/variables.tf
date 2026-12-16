variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "image" {
  description = "Published Guestbook container image reference"
  type        = string
}

variable "network" {
  description = "Name of a same-project VPC with private services access"
  type        = string
}

variable "subnet" {
  description = "Name of its Direct VPC egress subnet in the deployment region"
  type        = string
}

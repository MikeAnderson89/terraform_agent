variable "project_id" {
  description = "Project that holds every resource in this repo."
  type        = string
}

variable "region" {
  description = "Region for regional resources."
  type        = string
  default     = "us-east4"
}

variable "environment" {
  description = "Environment name: dev, uat or prod."
  type        = string
}

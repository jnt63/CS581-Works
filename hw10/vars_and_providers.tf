#defining providers and variables
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

#variables
variable "bucket_name" {
  description = "Existing GCS bucket name (not managed/destroyed by Terraform)"
  type        = string
  default     = "jasont63-nta"
}

variable "project_id" {
  type    = string
  default = "firstproject-508221"
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "zones" {
  type    = list(string)
  default = ["us-central1-a", "us-central1-b"]
}

variable "db_password" {
  type        = string
  description = "password for cloud SQL instance"
  sensitive   = true
}

provider "google" {
  project = var.project_id
  region  = var.region
  default_labels = {
    deployment-name = "my-deployment"
  }
}

#enable apis
resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "sqladmin.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "pubsub.googleapis.com",
    "storage.googleapis.com"
  ])
  service = each.key
  disable_on_destroy = false
}
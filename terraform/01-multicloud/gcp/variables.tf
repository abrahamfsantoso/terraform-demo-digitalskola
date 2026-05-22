variable "gcp_project_id" {
  description = "GCP project ID"
  type        = string
  default     = "terraform-demo-377910"
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "gcp_zone" {
  description = "GCP zone"
  type        = string
  default     = "us-central1-a"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "multicloud-demo"
}

variable "machine_type" {
  description = "GCP machine type"
  type        = string
  default     = "e2-micro"
}

variable "aws_tunnel_ip" {
  description = "AWS VPN tunnel outside IP — from: cd ../aws && terraform output -raw vpn_tunnel1_address"
  type        = string
  default     = ""
}

variable "preshared_key" {
  description = "Pre-shared key — from: cd ../aws && terraform output vpn_tunnel1_preshared_key"
  type        = string
  default     = ""
  sensitive   = true
}

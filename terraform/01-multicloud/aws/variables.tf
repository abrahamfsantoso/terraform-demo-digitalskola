variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "multicloud-demo"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "gcp_vpn_ip" {
  description = "GCP VPN gateway public IP — from: cd ../gcp && terraform output -raw vpn_gateway_ip"
  type        = string
  default     = ""
}

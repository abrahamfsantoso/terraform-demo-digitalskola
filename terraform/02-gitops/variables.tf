variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile name"
  type        = string
  default     = "terraform"
}

variable "project_name" {
  description = "Project name — also becomes the EKS cluster name"
  type        = string
  default     = "gitops-demo"
}

variable "node_instance_type" {
  description = "EC2 instance type for EKS worker nodes"
  type        = string
  default     = "t3.medium"
}

variable "node_desired_count" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 4
}

variable "git_repo_url" {
  description = "Git repo ArgoCD syncs the guestbook app from"
  type        = string
  default     = "https://github.com/abrahamfsantoso/argocd-example-apps"
}

variable "git_revision" {
  description = "Branch or tag for ArgoCD to track"
  type        = string
  default     = "master"
}

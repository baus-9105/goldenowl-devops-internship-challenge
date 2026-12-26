variable "region" {
  type        = string
  description = "AWS region"
}

variable "azs" {
  type        = list(string)
  description = "List of availability zones"
}

variable "base_cidr" {
  type        = string
  description = "VPC CIDR block"
}

variable "github_repo" {
  type        = string
  description = "owner/repo format, e.g., ndbau/goldenowl-devops-internship-challenge"
}

variable "create_github_oidc_provider" {
  type        = bool
  description = "Set to true if the AWS account does not have a GitHub Actions OIDC provider"
  default     = false
}

variable "enable_ssm_for_ec2" {
  type        = bool
  description = "Attach SSM Session Manager to EC2 instances in the private subnet for debugging without SSH"
  default     = true
}

data "aws_caller_identity" "current" {}

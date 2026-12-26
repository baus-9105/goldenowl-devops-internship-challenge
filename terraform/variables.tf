variable "region" {
  type = string
  description = "AWS region"
}

variable "azs" {
  type = list(string)
  description = "List of availability zones"
}

variable "base_cidr" {
  type = string
  description = "VPC CIDR block"
}
variable "base_cidr" {
  type        = string
  description = "VPC CIDR block"
}

variable "azs" {
  type        = list(string)
  description = "List of Availability Zones"
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags applied to resources"
  default     = {}
}
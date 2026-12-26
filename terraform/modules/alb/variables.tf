variable "vpc_id" {
  type        = string
  description = "VPC ID containing the ALB and Target Group"
}

variable "public_subnet_ids" {
  type        = list(string)
  description = "List of public subnet IDs attached to the ALB"
}

variable "alb_sg_id" {
  type        = string
  description = "Security Group ID attached to the ALB"
}

variable "health_check_path" {
  type        = string
  description = "Health check path for the Target Group"
  default     = "/health"
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags applied to resources"
  default     = {}
}
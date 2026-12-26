variable "private_subnet_ids" {
  type        = list(string)
  description = "List of private subnet IDs running the Auto Scaling Group"
}

variable "app_sg_id" {
  type        = string
  description = "Security Group ID attached to EC2 instances"
}

variable "target_group_arn" {
  type        = string
  description = "ARN of the Target Group attached to the ASG"
}

variable "instance_type" {
  type        = string
  description = "Type of EC2 instance"
  default     = "t3.micro"
}

variable "iam_instance_profile_name" {
  type        = string
  description = "IAM Instance Profile name attached to EC2 instances in the Launch Template"
  default     = null
}

variable "min_size" {
  type        = number
  description = "Minimum number of instances in the ASG"
  default     = 2
}

variable "max_size" {
  type        = number
  description = "Maximum number of instances in the ASG"
  default     = 4
}

variable "desired_capacity" {
  type        = number
  description = "Desired number of instances in the ASG"
  default     = 2
}

variable "common_tags" {
  type        = map(string)
  description = "Common tags applied to resources"
  default     = {}
}
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = module.network.public_subnet_ids
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks"
  value       = module.network.public_subnet_cidrs
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = module.network.private_subnet_ids
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks"
  value       = module.network.private_subnet_cidrs
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.alb_dns_name
}

output "app_sg_id" {
  description = "Security Group ID attached to EC2 instances"
  value       = module.network.app_sg_id
}

output "launch_template_id" {
  description = "Value to be pasted into GitHub variable LAUNCH_TEMPLATE_ID"
  value       = module.compute.launch_template_id
}

output "asg_name" {
  description = "Value to be pasted into GitHub variable ASG_NAME"
  value       = module.compute.asg_name
}

output "ecr_repository_url" {
  description = "URL of ECR repository to push image"
  value       = aws_ecr_repository.app.repository_url
}

output "ec2_instance_profile_name" {
  description = "Name of IAM Instance Profile attached to Launch Template"
  value       = aws_iam_instance_profile.ec2_app.name
}

output "github_cd_role_arn" {
  description = "Value to be pasted into GitHub Secret AWS_CD_ROLE_ARN"
  value       = aws_iam_role.github_cd.arn
}
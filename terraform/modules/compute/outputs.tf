output "launch_template_id" {
  description = "ID của Launch Template"
  value       = aws_launch_template.app.id
}

output "asg_name" {
  description = "Tên của Auto Scaling Group"
  value       = aws_autoscaling_group.app.name
}
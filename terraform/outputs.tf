output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = [for s in aws_subnet.public_subnet : s.id]
}

output "public_subnet_cidrs" {
  value = [for s in aws_subnet.public_subnet : s.cidr_block]
}

output "private_subnet_ids" {
  value = [for s in aws_subnet.private_subnet : s.id]
}

output "private_subnet_cidrs" {
  value = [for s in aws_subnet.private_subnet : s.cidr_block]
}
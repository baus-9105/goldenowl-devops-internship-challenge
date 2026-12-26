locals {
  az_map = { for idx, az in var.azs : az => idx }
}

resource "aws_vpc" "main" {
  cidr_block           = var.base_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.common_tags, {
    Name = "GoldenOwl-VPC"
  })
}

resource "aws_subnet" "public_subnet" {
  for_each = local.az_map

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.base_cidr, 8, each.value)
  availability_zone       = each.key
  map_public_ip_on_launch = true

  tags = merge(var.common_tags, {
    Name = "Public Subnet (${each.key})"
  })
}

resource "aws_subnet" "private_subnet" {
  for_each = local.az_map

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.base_cidr, 8, each.value + length(var.azs))
  availability_zone       = each.key
  map_public_ip_on_launch = false

  tags = merge(var.common_tags, {
    Name = "Private Subnet (${each.key})"
  })
}

resource "aws_internet_gateway" "main_gw" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "GoldenOwl Gateway"
  })
}

resource "aws_eip" "nat_eip" {
  for_each = local.az_map
  domain   = "vpc"

  tags = merge(var.common_tags, {
    Name = "NAT EIP (${each.key})"
  })
}

resource "aws_nat_gateway" "nat_gw" {
  for_each = local.az_map

  allocation_id = aws_eip.nat_eip[each.key].id
  subnet_id     = aws_subnet.public_subnet[each.key].id

  tags = merge(var.common_tags, {
    Name = "NAT (${each.key})"
  })

  depends_on = [aws_internet_gateway.main_gw]
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "Public RT"
  })
}

resource "aws_route" "public_internet_gateway" {
  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main_gw.id
}

resource "aws_route_table" "private_rt" {
  for_each = local.az_map

  vpc_id = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "Private RT (${each.key})"
  })
}

resource "aws_route" "private_nat_gateway" {
  for_each = local.az_map

  route_table_id         = aws_route_table.private_rt[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_gw[each.key].id
}

resource "aws_route_table_association" "public_rta" {
  for_each = local.az_map

  subnet_id      = aws_subnet.public_subnet[each.key].id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "private_rta" {
  for_each = local.az_map

  subnet_id      = aws_subnet.private_subnet[each.key].id
  route_table_id = aws_route_table.private_rt[each.key].id
}

resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "ALB network traffic"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "80 from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound internet traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, {
    Name = "GoldenOwl-ALB-SG"
  })
}

resource "aws_security_group" "app_sg" {
  name        = "app-sg"
  description = "Application network traffic"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "80 from ALB SG"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    description = "Allow outbound internet traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, {
    Name = "GoldenOwl-App-SG"
  })
}
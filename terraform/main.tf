locals {
  common_tags = {
    Terraform   = "true"
    Environment = "dev"
    Company     = "GoldenOwl"
  }

  az_map = { for idx, az in var.azs : az => idx }
}

module "network" {
  source = "./modules/network"

  base_cidr   = var.base_cidr
  azs         = var.azs
  common_tags = local.common_tags
}

module "alb" {
  source = "./modules/alb"

  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.network.alb_sg_id
  health_check_path = "/health"
  common_tags       = local.common_tags
}

module "compute" {
  source = "./modules/compute"

  private_subnet_ids        = module.network.private_subnet_ids
  app_sg_id                 = module.network.app_sg_id
  target_group_arn          = module.alb.target_group_arn
  instance_type             = "t3.micro"
  iam_instance_profile_name = aws_iam_instance_profile.ec2_app.name
  min_size                  = 2
  max_size                  = 4
  desired_capacity          = 2
  common_tags               = local.common_tags
}
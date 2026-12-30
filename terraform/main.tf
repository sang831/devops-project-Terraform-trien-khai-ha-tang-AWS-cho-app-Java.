module "vpc" {
  source = "./module/vpc"

  environment     = var.environment
  vpc_cidr        = var.vpc_cidr
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
  azs             = var.availability_zones
}

module "security" {
  source = "./module/security"

  environment = var.environment
  vpc_id      = module.vpc.vpc_id
}

module "rds" {
  source = "./module/rds"

  environment          = var.environment
  subnet_ids           = module.vpc.private_subnet_ids
  db_security_group_id = module.security.db_security_group_id
  db_name              = var.db_name
  db_username          = var.db_username
  db_password          = var.db_password
  db_multi_az          = var.db_multi_az
}

resource "aws_ssm_parameter" "db_password" {
  name        = "/${var.environment}/java-login-app/db-password"
  description = "RDS MySQL password for java-login-app"
  type        = "SecureString"
  value       = var.db_password
}

module "ecr" {
  source = "./module/ecr"

  environment     = var.environment
  repository_name = var.ecr_repository_name
}

module "alb" {
  source = "./module/alb"

  environment           = var.environment
  vpc_id                = module.vpc.vpc_id
  public_subnet_ids     = module.vpc.public_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id
  app_port              = var.app_port
}

module "asg" {
  source = "./module/asg"

  environment                = var.environment
  aws_region                 = var.aws_region
  private_subnet_ids         = module.vpc.private_subnet_ids
  app_security_group_id      = module.security.app_security_group_id
  target_group_arn           = module.alb.target_group_arn
  instance_type              = var.instance_type
  min_size                   = var.asg_min_size
  max_size                   = var.asg_max_size
  desired_capacity           = var.asg_desired_capacity
  ecr_repository_url         = module.ecr.repository_url
  image_tag                  = var.image_tag
  app_port                   = var.app_port
  rds_endpoint               = module.rds.rds_endpoint
  db_name                    = var.db_name
  db_username                = var.db_username
  db_password_ssm_param_name = aws_ssm_parameter.db_password.name
}

module "monitoring" {
  source = "./module/monitoring"

  environment             = var.environment
  asg_name                = module.asg.asg_name
  rds_instance_id         = module.rds.rds_instance_id
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
}

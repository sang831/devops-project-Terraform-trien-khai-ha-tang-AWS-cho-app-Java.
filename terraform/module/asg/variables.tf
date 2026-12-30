variable "environment" {
  description = "Environment name"
  type        = string
}

variable "aws_region" {
  description = "AWS region for ECR login and SSM Parameter Store"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for the ASG"
  type        = list(string)
}

variable "app_security_group_id" {
  description = "ID of the security group for the application instances"
  type        = string
}

variable "target_group_arn" {
  description = "ARN of the target group for the ASG"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the ASG"
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Minimum number of instances in the ASG"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Maximum number of instances in the ASG"
  type        = number
  default     = 2
}

variable "desired_capacity" {
  description = "Desired number of instances in the ASG"
  type        = number
  default     = 1
}

variable "ecr_repository_url" {
  description = "URL of the ECR repository for the application"
  type        = string
}

variable "image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = "v1"
}

variable "app_port" {
  description = "Port on which the application container listens"
  type        = number
  default     = 4040
}

variable "rds_endpoint" {
  description = "Endpoint (host:port) of the RDS database"
  type        = string
}

variable "db_name" {
  description = "Database name"
  type        = string
}

variable "db_username" {
  description = "Database username"
  type        = string
}

variable "db_password_ssm_param_name" {
  description = "SSM Parameter Store name (starting with '/') holding the database password"
  type        = string
}

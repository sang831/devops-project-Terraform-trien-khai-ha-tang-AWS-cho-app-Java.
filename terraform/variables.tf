variable "environment" {
  description = "Environment name (e.g. dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "List of public subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnets" {
  description = "List of private subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "app_port" {
  description = "Port on which the Spring Boot app listens"
  type        = number
  default     = 4040
}

variable "ecr_repository_name" {
  description = "Name of the ECR repository"
  type        = string
  default     = "java-login-app"
}

variable "image_tag" {
  description = "Docker image tag in ECR to deploy on EC2"
  type        = string
  default     = "v1"
}

variable "db_name" {
  description = "Name of the RDS MySQL database"
  type        = string
  default     = "UserDB"
}

variable "db_username" {
  description = "Master username for the RDS MySQL database"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "Master password for the RDS MySQL database (supply via terraform.tfvars or TF_VAR_db_password)"
  type        = string
  sensitive   = true
}

variable "db_multi_az" {
  description = "Enable Multi-AZ for RDS (false for lab cost savings)"
  type        = bool
  default     = false
}

variable "instance_type" {
  description = "EC2 instance type for the ASG"
  type        = string
  default     = "t3.micro"
}

variable "asg_min_size" {
  description = "Minimum number of instances in the ASG"
  type        = number
  default     = 1
}

variable "asg_max_size" {
  description = "Maximum number of instances in the ASG"
  type        = number
  default     = 2
}

variable "asg_desired_capacity" {
  description = "Desired number of instances in the ASG"
  type        = number
  default     = 1
}

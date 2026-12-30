variable "environment" {
  description = "Environment name"
  type        = string
}

variable "asg_name" {
  description = "Name of the Auto Scaling Group"
  type        = string
}

variable "rds_instance_id" {
  description = "ID of the RDS instance to monitor"
  type        = string
}

variable "alb_arn_suffix" {
  description = "ARN suffix of the ALB to monitor"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "ARN suffix of the target group to monitor"
  type        = string
}

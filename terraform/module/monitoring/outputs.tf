output "log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.main.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.main.arn
}

output "alarm_arns" {
  description = "List of CloudWatch metric alarm ARNs"
  value = [
    aws_cloudwatch_metric_alarm.asg_cpu_high.arn,
    aws_cloudwatch_metric_alarm.rds_cpu_high.arn,
    aws_cloudwatch_metric_alarm.rds_free_storage_low.arn,
    aws_cloudwatch_metric_alarm.alb_unhealthy_hosts.arn,
  ]
}

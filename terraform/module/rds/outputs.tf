output "rds_instance_id" {
  description = "ID of the RDS instance"
  value       = aws_db_instance.main.id
}
output "rds_endpoint" {
  description = "Endpoint of the RDS instance"
  value       = aws_db_instance.main.endpoint
}
output "rds_address" {
  description = "Address of the RDS instance"
  value       = aws_db_instance.main.address
}
output "rds_port" {
  description = "Port of the RDS instance"
  value       = aws_db_instance.main.port
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.redshift_vpc.id
}

output "subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public_subnet.id
}

output "security_group_id" {
  description = "ID of the security group"
  value       = aws_security_group.redshift_sg.id
}

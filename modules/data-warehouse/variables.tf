variable "resource_postfix" {
  description = "Resource postfix for unique naming"
  type        = string
}

variable "redshift_cluster_id" {
  description = "Redshift cluster identifier"
  type        = string
}

variable "redshift_secret_name" {
  description = "Name of the Redshift secret"
  type        = string
}

variable "redshift_role_arn" {
  description = "ARN of the Redshift IAM role"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet"
  type        = string
}

variable "security_group_id" {
  description = "ID of the security group"
  type        = string
}

variable "resource_postfix" {
  description = "Resource postfix for unique naming"
  type        = string
}

variable "redshift_role_name" {
  description = "Name of the Redshift IAM role"
  type        = string
}

variable "glue_role_name" {
  description = "Name of the Glue IAM role"
  type        = string
}

variable "step_functions_role_name" {
  description = "Name of the Step Functions IAM role"
  type        = string
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket"
  type        = string
}

variable "glue_job_arn" {
  description = "ARN of the Glue job"
  type        = string
}

variable "redshift_secret_arn" {
  description = "ARN of the Redshift secret"
  type        = string
}

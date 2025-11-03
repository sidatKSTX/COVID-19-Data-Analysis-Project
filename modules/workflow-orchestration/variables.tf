variable "step_function_advanced_name" {
  description = "Name of the advanced Step Function"
  type        = string
}

variable "step_functions_role_arn" {
  description = "ARN of the Step Functions IAM role"
  type        = string
}

variable "copy_github_lambda_arn" {
  description = "ARN of the copy GitHub Lambda function"
  type        = string
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket"
  type        = string
}

variable "glue_job_name" {
  description = "Name of the Glue job"
  type        = string
}

variable "redshift_cluster_id" {
  description = "Redshift cluster identifier"
  type        = string
}

variable "redshift_database_name" {
  description = "Redshift database name"
  type        = string
}

variable "redshift_secret_arn" {
  description = "ARN of the Redshift secret"
  type        = string
}

variable "redshift_role_arn" {
  description = "ARN of the Redshift IAM role"
  type        = string
}

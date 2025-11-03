variable "resource_postfix" {
  description = "Resource postfix for unique naming"
  type        = string
}

variable "copy_github_lambda_name" {
  description = "Name of the copy GitHub Lambda function"
  type        = string
}

variable "launch_glue_lambda_name" {
  description = "Name of the launch Glue Lambda function"
  type        = string
}

variable "glue_status_lambda_name" {
  description = "Name of the Glue status Lambda function"
  type        = string
}

variable "lambda_role_arn" {
  description = "ARN of the Lambda IAM role"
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

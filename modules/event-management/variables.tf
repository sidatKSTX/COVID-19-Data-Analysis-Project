variable "resource_postfix" {
  description = "Resource postfix for unique naming"
  type        = string
}

variable "launch_glue_lambda_arn" {
  description = "ARN of the launch Glue Lambda function"
  type        = string
}

variable "launch_glue_lambda_name" {
  description = "Name of the launch Glue Lambda function"
  type        = string
}

variable "glue_status_lambda_arn" {
  description = "ARN of the Glue status Lambda function"
  type        = string
}

variable "glue_status_lambda_name" {
  description = "Name of the Glue status Lambda function"
  type        = string
}

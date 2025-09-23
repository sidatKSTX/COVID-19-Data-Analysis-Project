# Generate a random suffix for resource names to avoid conflicts
resource "random_id" "resource_suffix" {
  byte_length = 4
}

# Local values for consistent naming
locals {
  resource_prefix = "covid19-${random_id.resource_suffix.hex}"
  
  # Resource names with random prefix
  s3_bucket_name = "${local.resource_prefix}-data"
  redshift_cluster_id = "${local.resource_prefix}-cluster"
  redshift_secret_name = "${local.resource_prefix}-db-credentials"
  glue_job_name = "${local.resource_prefix}-glue-job"
  step_function_name = "${local.resource_prefix}-pipeline"
  step_function_advanced_name = "${local.resource_prefix}-pipeline-advanced"
  
  # IAM role names
  redshift_role_name = "${local.resource_prefix}-redshift-role"
  glue_role_name = "${local.resource_prefix}-glue-role"
  step_functions_role_name = "${local.resource_prefix}-sf-role"
  
  # Lambda function names
  copy_github_lambda_name = "${local.resource_prefix}-copy-github"
  launch_glue_lambda_name = "${local.resource_prefix}-launch-glue"
  glue_status_lambda_name = "${local.resource_prefix}-glue-status"
}

# Output the generated prefix for reference
output "resource_prefix" {
  description = "Generated resource prefix for this deployment"
  value = local.resource_prefix
}
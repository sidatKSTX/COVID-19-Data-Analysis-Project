# Generate a random suffix for resource names to avoid conflicts
resource "random_id" "resource_suffix" {
  byte_length = 4
}

# Local values for consistent naming
locals {
  resource_postfix = random_id.resource_suffix.hex
  
  # Resource names matching architecture diagram
  s3_bucket_name = "test-data-${local.resource_postfix}"
  redshift_cluster_id = "processeddata-cluster-${local.resource_postfix}"
  redshift_secret_name = "db-credentials-${local.resource_postfix}"
  glue_job_name = "DataProcessing"
  step_function_name = "pipeline-${local.resource_postfix}"
  step_function_advanced_name = "pipeline-advanced-${local.resource_postfix}"
  
  # IAM role names
  redshift_role_name = "redshift-role-${local.resource_postfix}"
  glue_role_name = "glue-role-${local.resource_postfix}"
  step_functions_role_name = "sf-role-${local.resource_postfix}"
  
  # Lambda function names matching architecture diagram
  copy_github_lambda_name = "copyGithubS3_lambda"
  launch_glue_lambda_name = "launchGlueJob_lambda"
  glue_status_lambda_name = "GlueJobStatus"
}

# Output the generated postfix for reference
output "resource_postfix" {
  description = "Generated resource postfix for this deployment"
  value = local.resource_postfix
}
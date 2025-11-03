provider "aws" {
  region = "us-west-2"
}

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

# Data Storage Module
module "data_storage" {
  count  = var.enable_data_storage ? 1 : 0
  source = "./modules/data-storage"
  
  s3_bucket_name = local.s3_bucket_name
  glue_job_name = local.glue_job_name
}

# Networking Module
module "networking" {
  count  = var.enable_networking ? 1 : 0
  source = "./modules/networking"
  
  resource_postfix = local.resource_postfix
}

# IAM Security Module
module "iam_security" {
  count  = var.enable_iam_security ? 1 : 0
  source = "./modules/iam-security"
  
  resource_postfix = local.resource_postfix
  redshift_role_name = local.redshift_role_name
  glue_role_name = local.glue_role_name
  step_functions_role_name = local.step_functions_role_name
  s3_bucket_name = local.s3_bucket_name
  glue_job_arn = var.enable_data_processing ? module.data_processing[0].glue_job_arn : ""
  redshift_secret_arn = var.enable_data_warehouse ? module.data_warehouse[0].redshift_secret_arn : ""
}

# Data Warehouse Module
module "data_warehouse" {
  count  = var.enable_data_warehouse ? 1 : 0
  source = "./modules/data-warehouse"
  
  resource_postfix = local.resource_postfix
  redshift_cluster_id = local.redshift_cluster_id
  redshift_secret_name = local.redshift_secret_name
  redshift_role_arn = var.enable_iam_security ? module.iam_security[0].redshift_role_arn : ""
  vpc_id = var.enable_networking ? module.networking[0].vpc_id : ""
  subnet_id = var.enable_networking ? module.networking[0].subnet_id : ""
  security_group_id = var.enable_networking ? module.networking[0].security_group_id : ""
}

# Data Processing Module
module "data_processing" {
  count  = var.enable_data_processing ? 1 : 0
  source = "./modules/data-processing"
  
  glue_job_name = local.glue_job_name
  glue_role_arn = var.enable_iam_security ? module.iam_security[0].glue_role_arn : ""
  s3_bucket_name = local.s3_bucket_name
}

# Compute Module (Lambda Functions)
module "compute" {
  count  = var.enable_compute ? 1 : 0
  source = "./modules/compute"
  
  resource_postfix = local.resource_postfix
  copy_github_lambda_name = local.copy_github_lambda_name
  launch_glue_lambda_name = local.launch_glue_lambda_name
  glue_status_lambda_name = local.glue_status_lambda_name
  lambda_role_arn = var.enable_iam_security ? module.iam_security[0].lambda_role_arn : ""
  s3_bucket_name = local.s3_bucket_name
  glue_job_name = local.glue_job_name
}

# Event Management Module
module "event_management" {
  count  = var.enable_event_management ? 1 : 0
  source = "./modules/event-management"
  
  resource_postfix = local.resource_postfix
  launch_glue_lambda_arn = var.enable_compute ? module.compute[0].launch_glue_lambda_arn : ""
  launch_glue_lambda_name = var.enable_compute ? module.compute[0].launch_glue_lambda_name : ""
  glue_status_lambda_arn = var.enable_compute ? module.compute[0].glue_status_lambda_arn : ""
  glue_status_lambda_name = var.enable_compute ? module.compute[0].glue_status_lambda_name : ""
}

# Logging Module
module "logging" {
  count  = var.enable_logging ? 1 : 0
  source = "./modules/logging"
  
  step_function_name = local.step_function_name
  step_function_advanced_name = local.step_function_advanced_name
}

# Workflow Orchestration Module
module "workflow_orchestration" {
  count  = var.enable_workflow_orchestration ? 1 : 0
  source = "./modules/workflow-orchestration"
  
  step_function_advanced_name = local.step_function_advanced_name
  step_functions_role_arn = var.enable_iam_security ? module.iam_security[0].step_functions_role_arn : ""
  copy_github_lambda_arn = var.enable_compute ? module.compute[0].copy_github_lambda_arn : ""
  s3_bucket_name = local.s3_bucket_name
  glue_job_name = local.glue_job_name
  redshift_cluster_id = local.redshift_cluster_id
  redshift_database_name = var.enable_data_warehouse ? module.data_warehouse[0].redshift_database_name : ""
  redshift_secret_arn = var.enable_data_warehouse ? module.data_warehouse[0].redshift_secret_arn : ""
  redshift_role_arn = var.enable_iam_security ? module.iam_security[0].redshift_role_arn : ""
}

# Utility Module
module "utility" {
  count  = var.enable_utility ? 1 : 0
  source = "./modules/utility"
}

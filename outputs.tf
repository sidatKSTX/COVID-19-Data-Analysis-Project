# Main outputs for the COVID-19 analysis pipeline

output "resource_postfix" {
  description = "Generated resource postfix for this deployment"
  value = local.resource_postfix
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket created for COVID-19 data"
  value       = var.enable_data_storage ? module.data_storage[0].s3_bucket_name : null
}

output "redshift_cluster_endpoint" {
  description = "Redshift cluster endpoint"
  value       = var.enable_data_warehouse ? module.data_warehouse[0].redshift_cluster_endpoint : null
}

output "redshift_cluster_id" {
  description = "Redshift cluster identifier"
  value       = var.enable_data_warehouse ? module.data_warehouse[0].redshift_cluster_id : null
}

output "glue_job_name" {
  description = "Name of the Glue job"
  value       = var.enable_data_processing ? module.data_processing[0].glue_job_name : null
}

output "lambda_function_names" {
  description = "Names of all Lambda functions"
  value = var.enable_compute ? {
    copy_github    = module.compute[0].copy_github_lambda_name
    launch_glue    = module.compute[0].launch_glue_lambda_name
    glue_status    = module.compute[0].glue_status_lambda_name
  } : null
}

output "step_functions_advanced_arn" {
  description = "ARN of the advanced COVID-19 data processing pipeline Step Functions state machine"
  value       = var.enable_workflow_orchestration ? module.workflow_orchestration[0].step_functions_advanced_arn : null
}

output "deployment_instructions" {
  description = "Instructions for running the pipeline"
  value = <<-EOT
    
    🚀 COVID-19 Analysis Pipeline Deployed Successfully!
    
    📋 Resource Summary:
    - Resource Postfix: ${local.resource_postfix}
    - S3 Bucket: ${var.enable_data_storage ? module.data_storage[0].s3_bucket_name : "Not deployed"}
    - Redshift Cluster: ${var.enable_data_warehouse ? module.data_warehouse[0].redshift_cluster_id : "Not deployed"}
    - Glue Job: ${var.enable_data_processing ? module.data_processing[0].glue_job_name : "Not deployed"}
    
    🔄 To run the pipeline:
    ${var.enable_workflow_orchestration ? "aws stepfunctions start-execution \\\n      --state-machine-arn ${module.workflow_orchestration[0].step_functions_advanced_arn} \\\n      --name execution-$(date +%s)" : "Step Functions not deployed"}
    
    📊 To query data in Redshift:
    SELECT * FROM public.covid19_data LIMIT 10;
    
    ✅ This deployment is safe to run multiple times!
  EOT
}
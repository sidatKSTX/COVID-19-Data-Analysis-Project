# Main outputs for the COVID-19 analysis pipeline

output "s3_bucket_name" {
  description = "Name of the S3 bucket created for COVID-19 data"
  value       = aws_s3_bucket.covid19_data.bucket
}

output "redshift_cluster_endpoint" {
  description = "Redshift cluster endpoint"
  value       = aws_redshift_cluster.covid19_cluster.endpoint
}

output "redshift_cluster_id" {
  description = "Redshift cluster identifier"
  value       = aws_redshift_cluster.covid19_cluster.cluster_identifier
}

output "glue_job_name" {
  description = "Name of the Glue job"
  value       = aws_glue_job.glue_job.name
}

output "lambda_function_names" {
  description = "Names of all Lambda functions"
  value = {
    copy_github    = aws_lambda_function.copyGitHubS3_lambda.function_name
    launch_glue    = aws_lambda_function.launchCovid19GlueJob_lambda.function_name
    glue_status    = aws_lambda_function.covid19GlueJobStatus_lambda.function_name
  }
}

output "deployment_instructions" {
  description = "Instructions for running the pipeline"
  value = <<-EOT
    
    🚀 COVID-19 Analysis Pipeline Deployed Successfully!
    
    📋 Resource Summary:
    - Resource Postfix: ${local.resource_postfix}
    - S3 Bucket: ${aws_s3_bucket.covid19_data.bucket}
    - Redshift Cluster: ${aws_redshift_cluster.covid19_cluster.cluster_identifier}
    - Glue Job: ${aws_glue_job.glue_job.name}
    
    🔄 To run the pipeline:
    aws stepfunctions start-execution \
      --state-machine-arn ${aws_sfn_state_machine.covid19_pipeline_advanced.arn} \
      --name execution-$(date +%s)
    
    📊 To query data in Redshift:
    SELECT * FROM public.covid19_data LIMIT 10;
    
    ✅ This deployment is safe to run multiple times!
  EOT
}
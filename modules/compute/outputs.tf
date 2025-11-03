output "copy_github_lambda_arn" {
  description = "ARN of the copy GitHub Lambda function"
  value       = aws_lambda_function.copyGitHubS3_lambda.arn
}

output "copy_github_lambda_name" {
  description = "Name of the copy GitHub Lambda function"
  value       = aws_lambda_function.copyGitHubS3_lambda.function_name
}

output "launch_glue_lambda_arn" {
  description = "ARN of the launch Glue Lambda function"
  value       = aws_lambda_function.launchCovid19GlueJob_lambda.arn
}

output "launch_glue_lambda_name" {
  description = "Name of the launch Glue Lambda function"
  value       = aws_lambda_function.launchCovid19GlueJob_lambda.function_name
}

output "glue_status_lambda_arn" {
  description = "ARN of the Glue status Lambda function"
  value       = aws_lambda_function.covid19GlueJobStatus_lambda.arn
}

output "glue_status_lambda_name" {
  description = "Name of the Glue status Lambda function"
  value       = aws_lambda_function.covid19GlueJobStatus_lambda.function_name
}

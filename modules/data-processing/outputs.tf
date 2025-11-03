output "glue_job_name" {
  description = "Name of the Glue job"
  value       = aws_glue_job.glue_job.name
}

output "glue_job_arn" {
  description = "ARN of the Glue job"
  value       = aws_glue_job.glue_job.arn
}

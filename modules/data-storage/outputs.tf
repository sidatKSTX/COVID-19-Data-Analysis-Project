output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.covid19_data.bucket
}

output "s3_bucket_id" {
  description = "ID of the S3 bucket"
  value       = aws_s3_bucket.covid19_data.id
}

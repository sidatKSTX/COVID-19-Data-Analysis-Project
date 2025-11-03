variable "s3_bucket_name" {
  description = "Name of the S3 bucket for COVID-19 data"
  type        = string
}

variable "glue_job_name" {
  description = "Name of the Glue job"
  type        = string
}

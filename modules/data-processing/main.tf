resource "aws_glue_job" "glue_job" {
  name     = var.glue_job_name
  role_arn = var.glue_role_arn

  command {
    script_location = "s3://${var.s3_bucket_name}/glue-scripts/my_glue_script.py"
    python_version  = "3"
  }

  glue_version = "3.0"
  max_capacity = 2
}

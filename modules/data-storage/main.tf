resource "aws_s3_bucket" "covid19_data" {
  bucket        = var.s3_bucket_name
  force_destroy = true
}

resource "aws_s3_object" "folders" {
  for_each = toset([
    "covid19/",
    "covid19/archival/",
    "covid19/archival/confirmed/",
    "covid19/archival/deaths/",
    "covid19/archival/recovered/",
    "covid19/bin/",
    "covid19/confirmed/",
    "covid19/deaths/",
    "covid19/processedData/",
    "covid19/recovered/"
  ])

  bucket = aws_s3_bucket.covid19_data.id
  key    = each.value
  content_type = "application/x-directory"
}

resource "aws_s3_object" "glue_script" {
  bucket = aws_s3_bucket.covid19_data.bucket
  key    = "glue-scripts/my_glue_script.py"
  source = "covid19-confirmed-test1_glue_job.py"
  etag   = filemd5("covid19-confirmed-test1_glue_job.py")
}

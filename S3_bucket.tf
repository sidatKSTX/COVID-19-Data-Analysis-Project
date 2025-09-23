provider "aws" {
  region = "us-west-2"
}

resource "aws_s3_bucket" "covid19_data" {
  bucket        = local.s3_bucket_name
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

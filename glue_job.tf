# Upload the local script to S3 inside the folder "glue-scripts/"
resource "aws_s3_object" "glue_script" {
  bucket = aws_s3_bucket.covid19_data.bucket
  key    = "glue-scripts/my_glue_script.py" # Folder + script name
  source = "covid19-confirmed-test1_glue_job.py"   # Local script path
  etag   = filemd5("covid19-confirmed-test1_glue_job.py")
}

# IAM Role for Glue
resource "aws_iam_role" "glue_role" {
  name = local.glue_role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "glue.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Policy for Glue to access S3
resource "aws_iam_policy" "glue_s3_policy" {
  name        = "glue-policy-${local.resource_postfix}"
  description = "Allows Glue to read script and write output to S3"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "arn:aws:s3:::${aws_s3_bucket.covid19_data.bucket}/glue-scripts/my_glue_script.py"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = "arn:aws:s3:::${aws_s3_bucket.covid19_data.bucket}/covid19/processedData/*" # Adjust as needed
      },
      {
        Effect   = "Allow"
        Action   = ["s3:*"]
        Resource = "arn:aws:s3:::*" # Adjust as needed
      },
      {
        "Effect": "Allow",
        "Action": [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        "Resource": "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# Attach IAM Policy to the Glue Role
resource "aws_iam_role_policy_attachment" "glue_s3_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = aws_iam_policy.glue_s3_policy.arn
}

# Glue Job
resource "aws_glue_job" "glue_job" {
  name     = local.glue_job_name
  role_arn = aws_iam_role.glue_role.arn

  command {
    script_location = "s3://${aws_s3_bucket.covid19_data.bucket}/glue-scripts/my_glue_script.py"
    python_version  = "3"
  }

  glue_version = "3.0"
  max_capacity = 2
}

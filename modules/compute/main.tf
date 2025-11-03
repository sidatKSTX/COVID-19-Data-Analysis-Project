resource "aws_lambda_function" "copyGitHubS3_lambda" {
  function_name = var.copy_github_lambda_name
  role          = var.lambda_role_arn
  handler       = "copyGitHubS3_lambda.lambda_handler"
  runtime       = "python3.9"
  timeout       = 900
  memory_size   = 512
  filename      = "dist/copyGitHubS3_lambda.zip"

  source_code_hash = filebase64sha256("dist/copyGitHubS3_lambda.zip")

  environment {
    variables = {
      S3_BUCKET      = var.s3_bucket_name
      EVENT_BUS_NAME = "default"
    }
  }

  tags = {
    Name        = "COVID-19 GitHub to S3 Data Ingestion"
    Environment = "production"
    Project     = "covid19-analysis"
    Version     = "2.0"
  }
}

resource "aws_lambda_function" "launchCovid19GlueJob_lambda" {
  function_name = var.launch_glue_lambda_name
  role          = var.lambda_role_arn
  handler       = "launchCovid19GlueJob_lambda.lambda_handler"
  runtime       = "python3.9"
  timeout       = 900
  memory_size   = 512
  filename      = "dist/launchCovid19GlueJob_lambda.zip"

  source_code_hash = filebase64sha256("dist/launchCovid19GlueJob_lambda.zip")

  environment {
    variables = {
      GLUE_JOB_NAME = var.glue_job_name
      S3_BUCKET     = var.s3_bucket_name
      EVENT_BUS_NAME = "default"
    }
  }

  tags = {
    Name        = "COVID-19 Glue Job Launcher"
    Environment = "production"
    Project     = "covid19-analysis"
    Version     = "2.0"
  }
}

resource "aws_lambda_function" "covid19GlueJobStatus_lambda" {
  function_name = var.glue_status_lambda_name
  role          = var.lambda_role_arn
  handler       = "covid19GlueJobStatus_lambda.lambda_handler"
  runtime       = "python3.9"
  timeout       = 900
  memory_size   = 512
  filename      = "dist/covid19GlueJobStatus_lambda.zip"

  source_code_hash = filebase64sha256("dist/covid19GlueJobStatus_lambda.zip")

  environment {
    variables = {
      GLUE_JOB_NAME           = var.glue_job_name
      S3_BUCKET              = var.s3_bucket_name
      EVENT_BUS_NAME         = "default"
      MAX_WAIT_TIME_MINUTES  = "60"
    }
  }

  tags = {
    Name        = "COVID-19 Glue Job Status Monitor"
    Environment = "production"
    Project     = "covid19-analysis"
    Version     = "2.0"
  }
}

# IAM Role for Lambda
resource "aws_iam_role" "lambda_role" {
  name = "${local.resource_prefix}-lambda-role"

  assume_role_policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Action": "sts:AssumeRole",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Effect": "Allow",
      "Sid": ""
    }
  ]
}
EOF
}

# IAM Policy for S3, EventBridge, and Glue
resource "aws_iam_policy" "lambda_policy" {
  name        = "${local.resource_prefix}-lambda-policy"
  description = "IAM policy for Lambda with S3 full access, EventBridge access, and Glue job trigger permission"

  policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:*"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "events:PutEvents"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "glue:*"
      ],
      "Resource": "*"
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
}
EOF
}

# Attach Policy to Role
resource "aws_iam_role_policy_attachment" "lambda_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# Enhanced Lambda Function for Data Ingestion from GitHub to S3
resource "aws_lambda_function" "copyGitHubS3_lambda" {
  function_name = local.copy_github_lambda_name
  role          = aws_iam_role.lambda_role.arn
  handler       = "copyGitHubS3_lambda.lambda_handler"
  runtime       = "python3.9"
  timeout       = 900
  memory_size   = 512
  filename      = "dist/copyGitHubS3_lambda.zip"

  source_code_hash = filebase64sha256("dist/copyGitHubS3_lambda.zip")

  environment {
    variables = {
      S3_BUCKET      = aws_s3_bucket.covid19_data.bucket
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

# Enhanced Lambda Function to Trigger Glue Job
resource "aws_lambda_function" "launchCovid19GlueJob_lambda" {
  function_name = local.launch_glue_lambda_name
  role          = aws_iam_role.lambda_role.arn
  handler       = "launchCovid19GlueJob_lambda.lambda_handler"
  runtime       = "python3.9"
  timeout       = 900
  memory_size   = 512
  filename      = "dist/launchCovid19GlueJob_lambda.zip"

  source_code_hash = filebase64sha256("dist/launchCovid19GlueJob_lambda.zip")

  environment {
    variables = {
      GLUE_JOB_NAME = aws_glue_job.glue_job.name
      S3_BUCKET     = aws_s3_bucket.covid19_data.bucket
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

# Enhanced Lambda Function for Glue Job Status Monitoring
resource "aws_lambda_function" "covid19GlueJobStatus_lambda" {
  function_name = local.glue_status_lambda_name
  role          = aws_iam_role.lambda_role.arn
  handler       = "covid19GlueJobStatus_lambda.lambda_handler"
  runtime       = "python3.9"
  timeout       = 900
  memory_size   = 512
  filename      = "dist/covid19GlueJobStatus_lambda.zip"

  source_code_hash = filebase64sha256("dist/covid19GlueJobStatus_lambda.zip")

  environment {
    variables = {
      GLUE_JOB_NAME           = aws_glue_job.glue_job.name
      S3_BUCKET              = aws_s3_bucket.covid19_data.bucket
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

# EventBridge Rule to receive events (for backward compatibility)
resource "aws_cloudwatch_event_rule" "lambda_event_rule" {
  name        = "${local.resource_prefix}-lambda-event-rule"
  description = "Event Rule for Lambda (Legacy - for backward compatibility)"

  event_pattern = <<EOF
{
  "source": ["arn:aws:lambda:us-east-2:127214180382:function:copyGitHubS3"],
  "detail-type": ["Lambda Function Execution Status Change"],
  "detail": {
    "status": ["success"]
  }
}
EOF

  tags = {
    Name        = "Legacy Lambda Event Rule"
    Environment = "production"
    Project     = "covid19-analysis"
    Legacy      = "true"
  }
}

# EventBridge Target to trigger Glue Job Lambda (for backward compatibility)
resource "aws_cloudwatch_event_target" "glue_lambda_target" {
  rule      = aws_cloudwatch_event_rule.lambda_event_rule.name
  target_id = "launchCovid19GlueJob_lambda_target"
  arn       = aws_lambda_function.launchCovid19GlueJob_lambda.arn
}

# Permission for EventBridge to invoke Glue Job Lambda (for backward compatibility)
resource "aws_lambda_permission" "eventbridge_glue_invoke" {
  statement_id  = "AllowEventBridgeGlueInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.launchCovid19GlueJob_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.lambda_event_rule.arn
}

# EventBridge Rule to trigger Lambda on Glue Job Completion (for backward compatibility)
resource "aws_cloudwatch_event_rule" "glue_job_status_rule" {
  name        = "${local.resource_prefix}-glue-status-rule"
  description = "Triggers when Glue job status is success (Legacy - for backward compatibility)"

  event_pattern = <<EOF
{
  "source": ["arn:aws:lambda:us-east-2:127214180382:function:launchCovid19GlueJob"],
  "detail-type": ["Lambda Function Execution Glue Job Status Check"],
  "detail": {
    "status": ["success"]
  }
}
EOF

  tags = {
    Name        = "Legacy Glue Job Status Rule"
    Environment = "production"
    Project     = "covid19-analysis"
    Legacy      = "true"
  }
}

# EventBridge Target to trigger Glue Job Completion Lambda (for backward compatibility)
resource "aws_cloudwatch_event_target" "glue_job_completion_status" {
  rule      = aws_cloudwatch_event_rule.glue_job_status_rule.name
  target_id = "covid19GlueJobStatus_lambda"
  arn       = aws_lambda_function.covid19GlueJobStatus_lambda.arn
}

# Permission for EventBridge to invoke Glue Job Completion Lambda (for backward compatibility)
resource "aws_lambda_permission" "eventbridge_glue_completion_invoke" {
  statement_id  = "AllowEventBridgeGlueCompletionInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.covid19GlueJobStatus_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.glue_job_status_rule.arn
}

# Note: CloudWatch Log Groups are automatically created by Lambda functions
# No need to define them explicitly as they already exist

# Output Lambda function ARNs
output "copyGitHubS3_lambda_arn" {
  description = "ARN of the copyGitHubS3 Lambda function"
  value       = aws_lambda_function.copyGitHubS3_lambda.arn
}

output "launchCovid19GlueJob_lambda_arn" {
  description = "ARN of the launchCovid19GlueJob Lambda function"
  value       = aws_lambda_function.launchCovid19GlueJob_lambda.arn
}

output "covid19GlueJobStatus_lambda_arn" {
  description = "ARN of the covid19GlueJobStatus Lambda function"
  value       = aws_lambda_function.covid19GlueJobStatus_lambda.arn
}
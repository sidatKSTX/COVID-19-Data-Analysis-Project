resource "aws_cloudwatch_event_rule" "lambda_event_rule" {
  name        = "lambda_event_rule-${var.resource_postfix}"
  description = "Event Rule for Lambda (Legacy - for backward compatibility)"

  event_pattern = <<EOF
{
  "source": ["covid19.data.ingestion"],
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

resource "aws_cloudwatch_event_target" "glue_lambda_target" {
  rule      = aws_cloudwatch_event_rule.lambda_event_rule.name
  target_id = "launchCovid19GlueJob_lambda_target"
  arn       = var.launch_glue_lambda_arn
}

resource "aws_lambda_permission" "eventbridge_glue_invoke" {
  statement_id  = "AllowEventBridgeGlueInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.launch_glue_lambda_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.lambda_event_rule.arn
}

resource "aws_cloudwatch_event_rule" "glue_job_status_rule" {
  name        = "glue_job_status_rule-${var.resource_postfix}"
  description = "Triggers when Glue job status is success (Legacy - for backward compatibility)"

  event_pattern = <<EOF
{
  "source": ["covid19.glue.launcher"],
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

resource "aws_cloudwatch_event_target" "glue_job_completion_status" {
  rule      = aws_cloudwatch_event_rule.glue_job_status_rule.name
  target_id = "covid19GlueJobStatus_lambda"
  arn       = var.glue_status_lambda_arn
}

resource "aws_lambda_permission" "eventbridge_glue_completion_invoke" {
  statement_id  = "AllowEventBridgeGlueCompletionInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.glue_status_lambda_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.glue_job_status_rule.arn
}

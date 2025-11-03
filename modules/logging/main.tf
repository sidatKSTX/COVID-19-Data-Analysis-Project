resource "aws_cloudwatch_log_group" "step_functions_logs" {
  name              = "/aws/states/${var.step_function_name}"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "step_functions_advanced_logs" {
  name              = "/aws/states/${var.step_function_advanced_name}"
  retention_in_days = 30
}

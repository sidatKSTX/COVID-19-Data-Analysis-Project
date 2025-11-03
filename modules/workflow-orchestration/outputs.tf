output "step_functions_advanced_arn" {
  description = "ARN of the advanced COVID-19 data processing pipeline Step Functions state machine"
  value       = aws_sfn_state_machine.covid19_pipeline_advanced.arn
}

output "step_functions_advanced_name" {
  description = "Name of the advanced COVID-19 data processing pipeline Step Functions state machine"
  value       = aws_sfn_state_machine.covid19_pipeline_advanced.name
}

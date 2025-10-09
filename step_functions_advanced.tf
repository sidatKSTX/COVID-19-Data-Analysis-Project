# Advanced Step Functions State Machine with better error handling and monitoring
resource "aws_sfn_state_machine" "covid19_pipeline_advanced" {
  name     = local.step_function_advanced_name
  role_arn = aws_iam_role.step_functions_role.arn

  definition = jsonencode({
    Comment = "Advanced COVID-19 Data Processing Pipeline with Error Handling and Monitoring"
    StartAt = "InitializePipeline"
    
    States = {
      "InitializePipeline" = {
        Type = "Pass"
        Parameters = {
          "execution_id.$" = "$$.Execution.Id"
          "start_time.$" = "$$.State.EnteredTime"
          "pipeline_version" = "2.0"
          "data_source" = "github"
          "target_s3_bucket" = aws_s3_bucket.covid19_data.bucket
        }
        Next = "CopyGitHubToS3"
      }
      
      "CopyGitHubToS3" = {
        Type = "Task"
        Resource = "arn:aws:states:::lambda:invoke"
        Parameters = {
          FunctionName = aws_lambda_function.copyGitHubS3_lambda.arn
          Payload = {
            "source" = "step-functions"
            "execution_id.$" = "$.execution_id"
            "pipeline_version" = "$.pipeline_version"
            "target_bucket" = "$.target_s3_bucket"
          }
        }
        ResultPath = "$.copyGitHubResult"
        Next = "ValidateCopyGitHubResult"
        Retry = [
          {
            ErrorEquals = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.SdkClientException"]
            IntervalSeconds = 2
            MaxAttempts = 3
            BackoffRate = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next = "CopyGitHubFailed"
            ResultPath = "$.error"
          }
        ]
      }
      
      "ValidateCopyGitHubResult" = {
        Type = "Choice"
        Choices = [
          {
            Variable = "$.copyGitHubResult.Payload.status"
            StringEquals = "success"
            Next = "LogCopyGitHubSuccess"
          },
          {
            Variable = "$.copyGitHubResult.Payload.status"
            StringEquals = "partial_success"
            Next = "LogCopyGitHubPartialSuccess"
          }
        ]
        Default = "CopyGitHubFailed"
      }
      
      "LogCopyGitHubSuccess" = {
        Type = "Pass"
        Parameters = {
          "execution_id.$" = "$.execution_id"
          "copy_status" = "success"
          "s3_location.$" = "$.copyGitHubResult.Payload.s3_location"
          "files_processed.$" = "$.copyGitHubResult.Payload.files_processed"
          "timestamp.$" = "$$.State.EnteredTime"
        }
        Next = "LaunchGlueJob"
      }
      
      "LogCopyGitHubPartialSuccess" = {
        Type = "Pass"
        Parameters = {
          "execution_id.$" = "$.execution_id"
          "copy_status" = "partial_success"
          "s3_location.$" = "$.copyGitHubResult.Payload.s3_location"
          "files_processed.$" = "$.copyGitHubResult.Payload.files_processed"
          "warning.$" = "$.copyGitHubResult.Payload.warning"
          "timestamp.$" = "$$.State.EnteredTime"
        }
        Next = "LaunchGlueJob"
      }
      
      "CopyGitHubFailed" = {
        Type = "Fail"
        Cause = "Failed to copy data from GitHub to S3"
        Error = "CopyGitHubError"
      }
      
      "LaunchGlueJob" = {
        Type = "Task"
        Resource = "arn:aws:states:::glue:startJobRun.sync"
        Parameters = {
          JobName = aws_glue_job.glue_job.name
          Arguments = {
            "--S3_BUCKET" = aws_s3_bucket.covid19_data.bucket
            "--S3_INPUT_PATH" = "covid19/"
            "--S3_OUTPUT_PATH" = "covid19/processedData/"
            "--JOB_NAME" = aws_glue_job.glue_job.name
            "--EXECUTION_TIME.$" = "$$.State.EnteredTime"
          }
        }
        ResultPath = "$.glueJobResult"
        Next = "LogPipelineSuccess"
        Retry = [
          {
            ErrorEquals = ["Glue.AWSGlueException", "Glue.ConcurrentRunsExceededException"]
            IntervalSeconds = 10
            MaxAttempts = 3
            BackoffRate = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next = "GlueJobFailed"
            ResultPath = "$.error"
          }
        ]
      }
      
      "GlueJobFailed" = {
        Type = "Fail"
        Cause = "Glue job execution failed"
        Error = "GlueJobExecutionError"
      }
      
      "LogPipelineSuccess" = {
        Type = "Pass"
        Parameters = {
          "execution_id.$" = "$.execution_id"
          "pipeline_status" = "SUCCESS"
          "glue_job_status" = "SUCCEEDED"
          "glue_job_run_id.$" = "$.glueJobResult.Id"
          "glue_job_run_state" = "SUCCEEDED"
          "s3_processed_data_location" = "s3://${aws_s3_bucket.covid19_data.bucket}/covid19/processedData/"
          "completion_time.$" = "$$.State.EnteredTime"
          "total_duration_seconds" = "$$.State.EnteredTime"
        }
        Next = "CheckTableExists"
      }



      "CheckTableExists" = {
        Type = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:executeStatement"
        Parameters = {
          ClusterIdentifier = aws_redshift_cluster.covid19_cluster.id
          Database          = aws_redshift_cluster.covid19_cluster.database_name
          SecretArn         = aws_secretsmanager_secret.redshift_db_secret.arn
          Sql               = "SELECT COUNT(*) as table_count FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'covid19_data';"
        }
        ResultPath = "$.checkTableExists"
        Next = "WaitCheckTableExists"
      }

      "WaitCheckTableExists" = {
        Type    = "Wait"
        Seconds = 5
        Next    = "DescribeCheckTableExists"
      }

      "DescribeCheckTableExists" = {
        Type     = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:describeStatement"
        Parameters = {
          "Id.$" = "$.checkTableExists.Id"
        }
        ResultPath = "$.checkTableExistsStatus"
        Next = "ChoiceCheckTableExists"
      }

      "ChoiceCheckTableExists" = {
        Type = "Choice"
        Choices = [
          {
            Variable     = "$.checkTableExistsStatus.Status"
            StringEquals = "FINISHED"
            Next         = "GetTableExistsResult"
          },
          {
            Variable     = "$.checkTableExistsStatus.Status"
            StringEquals = "FAILED"
            Next         = "ExecuteRedshiftCreateTable"
          },
          {
            Variable     = "$.checkTableExistsStatus.Status"
            StringEquals = "ABORTED"
            Next         = "ExecuteRedshiftCreateTable"
          }
        ]
        Default = "WaitCheckTableExists"
      }

      "GetTableExistsResult" = {
        Type = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:getStatementResult"
        Parameters = {
          "Id.$" = "$.checkTableExistsStatus.Id"
        }
        ResultPath = "$.tableExistsResult"
        Next = "DecideTableAction"
      }

      "DecideTableAction" = {
        Type = "Choice"
        Choices = [
          {
            Variable = "$.tableExistsResult.Records[0][0].LongValue"
            NumericEquals = 0
            Next = "ExecuteRedshiftCreateTable"
          }
        ]
        Default = "ExecuteRedshiftCopyData"
      }

      "ExecuteRedshiftCreateTable" = {
        Type = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:executeStatement"
        Parameters = {
          ClusterIdentifier = aws_redshift_cluster.covid19_cluster.id
          Database          = aws_redshift_cluster.covid19_cluster.database_name
          SecretArn         = aws_secretsmanager_secret.redshift_db_secret.arn
          Sql = "CREATE TABLE public.covid19_data (\"province/state\" varchar(200), \"country/region\" varchar(200), lat varchar(200), long varchar(200), dates date, confirmed int, death int, recovered int, month_year varchar(100), confirmed_daily int, deaths_daily int, recovered_daily int, load_dt date, load_dtm timestamp);"
        }
        ResultPath = "$.redshiftCreateTable"
        Next = "WaitRedshiftCreateTable"
      }

      "WaitRedshiftCreateTable" = {
        Type    = "Wait"
        Seconds = 5
        Next    = "DescribeRedshiftCreateTable"
      }

      "DescribeRedshiftCreateTable" = {
        Type     = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:describeStatement"
        Parameters = {
          "Id.$" = "$.redshiftCreateTable.Id"
        }
        ResultPath = "$.redshiftCreateTableStatus"
        Next = "ChoiceRedshiftCreateTable"
      }

      "ChoiceRedshiftCreateTable" = {
        Type = "Choice"
        Choices = [
          {
            Variable     = "$.redshiftCreateTableStatus.Status"
            StringEquals = "FINISHED"
            Next         = "ExecuteRedshiftCopyData"
          },
          {
            Variable     = "$.redshiftCreateTableStatus.Status"
            StringEquals = "FAILED"
            Next         = "GlueJobFailed"
          },
          {
            Variable     = "$.redshiftCreateTableStatus.Status"
            StringEquals = "ABORTED"
            Next         = "GlueJobFailed"
          }
        ]
        Default = "WaitRedshiftCreateTable"
      }

      "ExecuteRedshiftCopyData" = {
        Type = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:executeStatement"
        Parameters = {
          ClusterIdentifier = aws_redshift_cluster.covid19_cluster.id
          Database          = aws_redshift_cluster.covid19_cluster.database_name
          SecretArn         = aws_secretsmanager_secret.redshift_db_secret.arn
          Sql = "COPY public.covid19_data FROM 's3://${aws_s3_bucket.covid19_data.bucket}/covid19/processedData/' IAM_ROLE '${aws_iam_role.redshift_s3_role.arn}' FORMAT AS PARQUET;"
        }
        ResultPath = "$.redshiftCopyData"
        Next = "WaitRedshiftCopyData"
      }

      "WaitRedshiftCopyData" = {
        Type    = "Wait"
        Seconds = 10
        Next    = "DescribeRedshiftCopyData"
      }

      "DescribeRedshiftCopyData" = {
        Type     = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:describeStatement"
        Parameters = {
          "Id.$" = "$.redshiftCopyData.Id"
        }
        ResultPath = "$.redshiftCopyDataStatus"
        Next = "ChoiceRedshiftCopyData"
      }

      "ChoiceRedshiftCopyData" = {
        Type = "Choice"
        Choices = [
          {
            Variable     = "$.redshiftCopyDataStatus.Status"
            StringEquals = "FINISHED"
            Next         = "ExecuteRedshiftSelectSample"
          },
          {
            Variable     = "$.redshiftCopyDataStatus.Status"
            StringEquals = "FAILED"
            Next         = "GlueJobFailed"
          },
          {
            Variable     = "$.redshiftCopyDataStatus.Status"
            StringEquals = "ABORTED"
            Next         = "GlueJobFailed"
          }
        ]
        Default = "WaitRedshiftCopyData"
      }

      "ExecuteRedshiftSelectSample" = {
        Type = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:executeStatement"
        Parameters = {
          ClusterIdentifier = aws_redshift_cluster.covid19_cluster.id
          Database          = aws_redshift_cluster.covid19_cluster.database_name
          SecretArn         = aws_secretsmanager_secret.redshift_db_secret.arn
          Sql               = "SELECT * FROM public.covid19_data LIMIT 10;"
        }
        ResultPath = "$.redshiftSelect"
        Next = "WaitRedshiftSelect"
      }

      "WaitRedshiftSelect" = {
        Type    = "Wait"
        Seconds = 5
        Next    = "DescribeRedshiftSelect"
      }

      "DescribeRedshiftSelect" = {
        Type     = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:describeStatement"
        Parameters = {
          "Id.$" = "$.redshiftSelect.Id"
        }
        ResultPath = "$.redshiftSelectStatus"
        Next = "ChoiceRedshiftSelect"
      }

      "ChoiceRedshiftSelect" = {
        Type = "Choice"
        Choices = [
          {
            Variable     = "$.redshiftSelectStatus.Status"
            StringEquals = "FINISHED"
            Next         = "GetRedshiftSelectResult"
          },
          {
            Variable     = "$.redshiftSelectStatus.Status"
            StringEquals = "FAILED"
            Next         = "GlueJobFailed"
          },
          {
            Variable     = "$.redshiftSelectStatus.Status"
            StringEquals = "ABORTED"
            Next         = "GlueJobFailed"
          }
        ]
        Default = "WaitRedshiftSelect"
      }

      "GetRedshiftSelectResult" = {
        Type = "Task"
        Resource = "arn:aws:states:::aws-sdk:redshiftdata:getStatementResult"
        Parameters = {
          "Id.$" = "$.redshiftSelectStatus.Id"
        }
        ResultPath = "$.sampleQueryResult"
        Next = "PipelineSuccess"
      }
      
      "PipelineSuccess" = {
        Type = "Succeed"
        Comment = "COVID-19 data processing pipeline completed successfully"
      }
    }
  })

  tags = {
    Name        = "COVID19_Data_Processing_Pipeline_Advanced"
    Environment = "production"
    Project     = "covid19_analysis"
    Version     = "2_0"
  }
}

# CloudWatch Log Group for Advanced Step Functions
resource "aws_cloudwatch_log_group" "step_functions_advanced_logs" {
  name              = "/aws/states/${local.step_function_advanced_name}"
  retention_in_days = 30
}

# Output the Advanced Step Functions ARN
output "step_functions_advanced_arn" {
  description = "ARN of the advanced COVID-19 data processing pipeline Step Functions state machine"
  value       = aws_sfn_state_machine.covid19_pipeline_advanced.arn
}

output "step_functions_advanced_name" {
  description = "Name of the advanced COVID-19 data processing pipeline Step Functions state machine"
  value       = aws_sfn_state_machine.covid19_pipeline_advanced.name
}

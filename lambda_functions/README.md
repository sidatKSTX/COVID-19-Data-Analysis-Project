# COVID-19 Lambda Functions

This directory contains the enhanced Lambda functions for the COVID-19 data processing pipeline, designed to work seamlessly with AWS Step Functions.

## Overview

The Lambda functions have been completely rewritten to provide:
- **Better Error Handling**: Comprehensive error handling with detailed logging
- **Step Functions Integration**: Native support for Step Functions workflow
- **Backward Compatibility**: Still works with existing EventBridge workflows
- **Enhanced Monitoring**: Detailed CloudWatch logging and metrics
- **Improved Performance**: Optimized code with better resource utilization

## Lambda Functions

### 1. `copyGitHubS3_lambda.py`

**Purpose**: Downloads COVID-19 data from GitHub and uploads it to S3

**Features**:
- Downloads confirmed, deaths, and recovered case data
- Creates S3 folder structure automatically
- Handles partial failures gracefully
- Provides detailed success/failure reporting
- Supports both Step Functions and EventBridge

**Input Event**:
```json
{
  "source": "step-functions",
  "execution_id": "execution-123",
  "pipeline_version": "2.0",
  "target_bucket": "projectpro-covid19-test-data1"
}
```

**Output Response**:
```json
{
  "status": "success",
  "message": "All 3 files processed successfully",
  "execution_id": "execution-123",
  "execution_time_seconds": 45.2,
  "total_files": 3,
  "successful_downloads": 3,
  "failed_downloads": 0,
  "s3_location": "s3://projectpro-covid19-test-data1/covid19/",
  "files_processed": [...],
  "timestamp": "2024-01-01T12:00:00Z"
}
```

### 2. `launchCovid19GlueJob_lambda.py`

**Purpose**: Launches the COVID-19 Glue job for data transformation

**Features**:
- Validates Glue job existence and accessibility
- Checks S3 data availability
- Launches Glue job with proper parameters
- Waits for job to start running
- Provides comprehensive status reporting

**Input Event**:
```json
{
  "source": "step-functions",
  "execution_id": "execution-123",
  "s3_data_location": "s3://projectpro-covid19-test-data1/covid19/",
  "glue_job_name": "covid19-confirmed-test1",
  "pipeline_version": "2.0"
}
```

**Output Response**:
```json
{
  "status": "success",
  "message": "Glue job launched successfully",
  "execution_id": "execution-123",
  "execution_time_seconds": 12.5,
  "glue_job_name": "covid19-confirmed-test1",
  "job_run_id": "jr_1234567890",
  "s3_data_location": "s3://projectpro-covid19-test-data1/covid19/",
  "s3_validation": {...},
  "job_start_status": {...},
  "job_running_status": {...},
  "timestamp": "2024-01-01T12:00:00Z"
}
```

### 3. `covid19GlueJobStatus_lambda.py`

**Purpose**: Monitors the status of the running Glue job

**Features**:
- Tracks job execution progress
- Provides detailed status analysis
- Checks processed data availability
- Suggests next actions based on status
- Handles various job states (RUNNING, SUCCEEDED, FAILED, etc.)

**Input Event**:
```json
{
  "source": "step-functions",
  "execution_id": "execution-123",
  "glue_job_name": "covid19-confirmed-test1",
  "job_run_id": "jr_1234567890"
}
```

**Output Response**:
```json
{
  "status": "SUCCEEDED",
  "message": "Glue job completed successfully",
  "execution_id": "execution-123",
  "execution_time_seconds": 8.3,
  "glue_job_name": "covid19-confirmed-test1",
  "job_run_id": "jr_1234567890",
  "job_status": "SUCCEEDED",
  "status_analysis": {...},
  "data_availability": {...},
  "next_actions": [...],
  "timestamp": "2024-01-01T12:00:00Z"
}
```

## Dependencies

The Lambda functions require the following Python packages:

```
boto3>=1.26.0
requests>=2.28.0
botocore>=1.29.0
```

## Environment Variables

### `copyGitHubS3_lambda`
- `S3_BUCKET`: Target S3 bucket for COVID-19 data
- `EVENT_BUS_NAME`: EventBridge bus name for notifications

### `launchCovid19GlueJob_lambda`
- `GLUE_JOB_NAME`: Name of the Glue job to launch
- `S3_BUCKET`: S3 bucket containing COVID-19 data
- `EVENT_BUS_NAME`: EventBridge bus name for notifications

### `covid19GlueJobStatus_lambda`
- `GLUE_JOB_NAME`: Name of the Glue job to monitor
- `S3_BUCKET`: S3 bucket containing COVID-19 data
- `EVENT_BUS_NAME`: EventBridge bus name for notifications
- `MAX_WAIT_TIME_MINUTES`: Maximum wait time for job completion

## Building and Deployment

### 1. Build the Lambda Functions

```bash
# Make the build script executable
chmod +x build_lambda_functions.sh

# Build all Lambda functions
./build_lambda_functions.sh
```

This will:
- Install dependencies
- Package each function with its dependencies
- Create ZIP files in the `dist/` directory
- Clean up build artifacts

### 2. Deploy with Terraform

```bash
# Initialize Terraform
terraform init

# Plan the deployment
terraform plan

# Apply the configuration
terraform apply
```

## Testing

### Local Testing

You can test the Lambda functions locally using the AWS SAM CLI or by running them in a Docker container with the Lambda runtime.

### AWS Testing

1. **Deploy the functions** using Terraform
2. **Test individual functions** in the AWS Lambda console
3. **Test the complete pipeline** using the Step Functions test script

```bash
# Test the Step Functions pipeline
./test_step_functions.sh start
```

## Monitoring and Logging

### CloudWatch Logs

Each Lambda function creates detailed logs in CloudWatch:
- Function execution details
- Input/output data
- Error messages and stack traces
- Performance metrics

### CloudWatch Metrics

- Invocation count
- Duration
- Error count
- Throttle count

### Step Functions Integration

When called from Step Functions:
- Execution context is preserved
- Detailed status reporting
- Error handling with retry logic
- Progress tracking

## Error Handling

### Retry Logic

- **Automatic Retries**: Built-in retry for transient failures
- **Exponential Backoff**: Progressive delay between retries
- **Maximum Attempts**: Configurable retry limits

### Error States

- **Validation Errors**: Input validation failures
- **AWS Service Errors**: S3, Glue, or EventBridge errors
- **Timeout Errors**: Function execution timeouts
- **Resource Errors**: Missing resources or permissions

### Error Response Format

```json
{
  "status": "failed",
  "message": "Error description",
  "execution_id": "execution-123",
  "error": "Detailed error message",
  "timestamp": "2024-01-01T12:00:00Z"
}
```

## Performance Optimization

### Memory Allocation

- **copyGitHubS3_lambda**: 512 MB (handles file downloads)
- **launchCovid19GlueJob_lambda**: 512 MB (Glue job management)
- **covid19GlueJobStatus_lambda**: 512 MB (status monitoring)

### Timeout Configuration

- **Default Timeout**: 900 seconds (15 minutes)
- **Optimized for**: Long-running operations (file downloads, job monitoring)

### Cold Start Optimization

- **Dependency Management**: Minimal external dependencies
- **Code Structure**: Efficient imports and initialization
- **Resource Reuse**: AWS SDK client reuse

## Security

### IAM Permissions

Each function has minimal required permissions:
- S3 access for data operations
- Glue access for job management
- EventBridge access for notifications
- CloudWatch access for logging

### Data Validation

- Input parameter validation
- S3 bucket access verification
- Glue job existence checks
- Error message sanitization

## Troubleshooting

### Common Issues

1. **Permission Denied**
   - Check IAM role permissions
   - Verify S3 bucket access
   - Ensure Glue job access

2. **Timeout Errors**
   - Increase function timeout
   - Check network connectivity
   - Monitor resource usage

3. **Missing Dependencies**
   - Verify requirements.txt
   - Check Lambda layer configuration
   - Ensure all packages are included

### Debug Steps

1. **Check CloudWatch Logs**
   - Function execution logs
   - Error messages and stack traces
   - Performance metrics

2. **Verify Input Data**
   - Event structure validation
   - Required parameter presence
   - Data format correctness

3. **Test Individual Functions**
   - Test each function separately
   - Verify AWS service access
   - Check environment variables

## Migration from Old Functions

### Backward Compatibility

The new functions maintain backward compatibility:
- Same function names
- Compatible input/output formats
- EventBridge event support
- Existing IAM roles and policies

### Migration Steps

1. **Deploy new functions** alongside existing ones
2. **Test new functions** with sample data
3. **Update Step Functions** to use new functions
4. **Monitor execution** for any issues
5. **Remove old functions** once verified

### Rollback Plan

If issues arise:
1. **Revert Step Functions** to use old functions
2. **Investigate issues** in new function logs
3. **Fix and redeploy** new functions
4. **Test again** before switching

## Support and Maintenance

### Code Quality

- **Type Hints**: Python type annotations for better code clarity
- **Error Handling**: Comprehensive exception handling
- **Logging**: Structured logging for debugging
- **Documentation**: Inline code documentation

### Updates and Patches

- **Version Control**: Git-based version management
- **Change Tracking**: Detailed change logs
- **Testing**: Automated testing before deployment
- **Rollback**: Quick rollback capabilities

### Monitoring

- **Health Checks**: Regular function health monitoring
- **Performance Metrics**: Execution time and resource usage
- **Error Tracking**: Error rate and pattern analysis
- **Alerting**: Automated alerting for failures

## Next Steps

1. **Build and deploy** the new Lambda functions
2. **Test individual functions** for functionality
3. **Deploy Step Functions** pipeline
4. **Test complete workflow** end-to-end
5. **Monitor performance** and optimize as needed
6. **Document any customizations** or modifications

For additional support or questions, refer to the main project README or AWS documentation.

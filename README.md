# COVID-19 Analysis Pipeline with Terraform

This project deploys a complete COVID-19 data analysis pipeline on AWS using Terraform, including data ingestion, processing, and storage components with postfix naming convention.

## Architecture

![Architecture Diagram](architecture.png)

### Components

- **S3 Bucket**: `test-data-{postfix}` - Data storage for COVID-19 datasets
- **AWS Glue**: `DataProcessing` - ETL job for data processing
- **Amazon Redshift**: `processeddata-cluster-{postfix}` - Data warehouse for analytics
- **Lambda Functions**: Pipeline orchestration with meaningful names
  - `copyGithubS3_lambda` - Data ingestion from GitHub
  - `launchGlueJob_lambda` - Glue job launcher
  - `GlueJobStatus` - Job status monitoring
- **Step Functions**: `pipeline-advanced-{postfix}` - Workflow management
- **EventBridge**: Custom event sources for pipeline coordination

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.0 installed
- AWS account with necessary permissions

## Quick Start

1. **Clone and navigate to the project**:
   ```bash
   cd COVID-19-Data-Analysis-Project
   ```

2. **Initialize Terraform**:
   ```bash
   terraform init
   ```

3. **Plan the deployment**:
   ```bash
   terraform plan
   ```

4. **Deploy the infrastructure**:
   ```bash
   terraform apply
   ```
   Type `yes` when prompted to confirm.

5. **Run the pipeline**:
   
   **Option A: Using AWS CLI**
   ```bash
   # Get the Step Function ARN from outputs
   terraform output
   
   # Execute the pipeline
   aws stepfunctions start-execution \
     --state-machine-arn <STEP_FUNCTION_ARN> \
     --name execution-$(date +%s)
   ```
   
   **Option B: Using AWS Console**
   1. Go to AWS Step Functions console
   2. Find your state machine: `pipeline-advanced-{postfix}`
   3. Click "Start execution"
   4. Enter execution name (e.g., `manual-execution-1`)
   5. Leave input as `{}` (empty JSON object)
   6. Click "Start execution"
   7. Monitor the execution progress in real-time

## Project Structure

```
COVID-19-Data-Analysis-Project/
├── S3_bucket.tf              # S3 bucket configuration
├── redshift.tf               # Redshift cluster setup
├── glue_job.tf              # AWS Glue job definition
├── lambda.tf                # Lambda functions with postfix naming
├── step_functions.tf        # Roles and Polices for Step Functions
├── step_functions_advanced.tf # Advanced Step Functions workflow
├── variables.tf             # Postfix naming and variables
├── outputs.tf               # Deployment outputs
├── lambda_functions/        # Lambda function code
│   ├── copyGitHubS3_lambda.py
│   ├── launchCovid19GlueJob_lambda.py
│   └── covid19GlueJobStatus_lambda.py
└── covid19-confirmed-test1_glue_job.py # Glue job script
```

## Key Features

- **Postfix Naming Convention**: Uses random postfix for unique resource names
- **Architecture Alignment**: Resource names match the architecture diagram
- **Safe Redeployment**: Can be run multiple times safely
- **Complete Pipeline**: End-to-end data processing workflow
- **Monitoring**: Built-in status checking and error handling
- **Dynamic Resource References**: No hardcoded values, all resources reference each other dynamically
- **Meaningful EventBridge Sources**: Custom event patterns for better pipeline coordination

## Outputs

After deployment, you'll see:
- **S3 Bucket**: `test-data-{random-postfix}` for data storage
- **Redshift Cluster**: `processeddata-cluster-{random-postfix}` endpoint and credentials
- **Glue Job**: `DataProcessing` for ETL operations
- **Lambda Functions**: 
  - `copyGithubS3_lambda`
  - `launchGlueJob_lambda` 
  - `GlueJobStatus`
- **Step Function**: `pipeline-advanced-{random-postfix}` ARN for pipeline execution
- **Resource Postfix**: The generated random suffix for this deployment

## Data Access

Query processed data in Redshift:
```sql
SELECT * FROM public.covid19_data LIMIT 10;
```

## Troubleshooting

- Ensure AWS credentials are properly configured
- Check AWS region is set to `us-west-2`
- Verify IAM permissions for all AWS services used
- Monitor Step Function execution in AWS Console for pipeline status

## Cleanup

To destroy all resources:
```bash
terraform destroy
```
Type `yes` when prompted to confirm.
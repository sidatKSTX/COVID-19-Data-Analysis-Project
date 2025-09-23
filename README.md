# COVID-19 Analysis Pipeline with Terraform

This project deploys a complete COVID-19 data analysis pipeline on AWS using Terraform, including data ingestion, processing, and storage components.

## Architecture

- **S3 Bucket**: Data storage for COVID-19 datasets
- **AWS Glue**: ETL job for data processing
- **Amazon Redshift**: Data warehouse for analytics
- **Lambda Functions**: Pipeline orchestration
- **Step Functions**: Workflow management

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.0 installed
- AWS account with necessary permissions

## Quick Start

1. **Clone and navigate to the project**:
   ```bash
   cd covid19_analysis_SF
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
   ```bash
   # Get the Step Function ARN from outputs
   terraform output
   
   # Execute the pipeline
   aws stepfunctions start-execution \
     --state-machine-arn <STEP_FUNCTION_ARN> \
     --name execution-$(date +%s)
   ```

## Project Structure

```
covid19_analysis_SF/
├── S3_bucket.tf              # S3 bucket configuration
├── redshift.tf               # Redshift cluster setup
├── glue_job.tf              # AWS Glue job definition
├── lambda.tf                # Lambda functions
├── step_functions_advanced.tf # Step Functions workflow
├── variables.tf             # Resource naming and variables
├── outputs.tf               # Deployment outputs
├── lambda_functions/        # Lambda function code
└── covid19-confirmed-test1_glue_job.py # Glue job script
```

## Key Features

- **Automated Resource Naming**: Uses random suffixes to avoid conflicts
- **Safe Redeployment**: Can be run multiple times safely
- **Complete Pipeline**: End-to-end data processing workflow
- **Monitoring**: Built-in status checking and error handling

## Outputs

After deployment, you'll see:
- S3 bucket name for data storage
- Redshift cluster endpoint and credentials
- Lambda function names
- Step Function ARN for pipeline execution

## Cleanup

To destroy all resources:
```bash
terraform destroy
```
Type `yes` when prompted to confirm.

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
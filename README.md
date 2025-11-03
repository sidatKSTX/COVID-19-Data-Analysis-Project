# COVID-19 Analysis Pipeline with Terraform

This project deploys a complete COVID-19 data analysis pipeline on AWS using Terraform, including data ingestion, processing, and storage components with postfix naming convention.

## 🏗️ Modular Architecture (NEW!)

This project has been **modularized** into 10 distinct modules for better organization, maintainability, and selective deployment.

### 📚 Execution Guides
- **[📖 Complete Execution Guide](README-EXECUTION-GUIDE.md)** - Detailed instructions for all deployment methods
- **[⚡ Quick Reference Cheat Sheet](MODULE-EXECUTION-CHEATSHEET.md)** - Fast commands and one-liners
- **[🔧 Modular Architecture Details](README-MODULAR.md)** - Technical module documentation

## Architecture

![Architecture Diagram](architecture.png)

### Components (49 Resources across 10 Modules)

- **S3 Bucket**: `test-data-{postfix}` - Data storage for COVID-19 datasets
- **AWS Glue**: `DataProcessing` - ETL job for data processing
- **Amazon Redshift**: `processeddata-cluster-{postfix}` - Data warehouse for analytics
- **Lambda Functions**: Pipeline orchestration with meaningful names
  - `copyGithubS3_lambda` - Data ingestion from GitHub
  - `launchGlueJob_lambda` - Glue job launcher
  - `GlueJobStatus` - Job status monitoring
- **Step Functions**: `pipeline-advanced-{postfix}` - Workflow management
- **EventBridge**: Custom event sources for pipeline coordination

### Module Structure
```
modules/
├── data-storage/          # S3 bucket and objects (12 resources)
├── data-warehouse/        # Redshift cluster and secrets (4 resources)
├── data-processing/       # AWS Glue job (1 resource)
├── compute/              # Lambda functions (3 resources)
├── workflow-orchestration/ # Step Functions (1 resource)
├── event-management/     # EventBridge rules and targets (6 resources)
├── logging/              # CloudWatch log groups (2 resources)
├── iam-security/         # IAM roles, policies, attachments (12 resources)
├── networking/           # VPC, subnets, security groups (7 resources)
└── utility/              # Utility resources (1 resource)
```

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.0 installed
- AWS account with necessary permissions

## 🚀 Quick Start Options

### Option 1: Complete Deployment (All 49 Resources)
```bash
cd COVID-19-Data-Analysis-Project
terraform init
terraform plan  # Verify 49 resources
terraform apply
```

### Option 2: Selective Deployment
```bash
# Deploy only data pipeline (no Redshift)
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false"

# Deploy minimal development environment
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false" \
  -var="enable_event_management=false" \
  -var="enable_workflow_orchestration=false"
```

### Option 3: Module-by-Module Deployment
```bash
# Deploy foundation (20 resources)
terraform apply \
  -target="random_id.resource_suffix" \
  -target="module.data_storage[0]" \
  -target="module.networking[0]"

# Deploy security (12 resources)
terraform apply -target="module.iam_security[0]"

# Continue with other modules...
```

## 🎮 Pipeline Execution

After successful deployment, run the pipeline:

```bash
# Get Step Functions ARN
STEP_FUNCTION_ARN=$(terraform output -raw step_functions_advanced_arn)

# Execute pipeline
aws stepfunctions start-execution \
  --state-machine-arn $STEP_FUNCTION_ARN \
  --name execution-$(date +%s)
```

**Alternative: AWS Console**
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
├── main.tf                      # Main Terraform configuration with module calls
├── modules.tf                   # Module control variables
├── variables.tf                 # Main variables
├── outputs.tf                   # Main outputs
├── modules/                     # Modular Terraform code
│   ├── data-storage/           # S3 bucket and objects (12 resources)
│   ├── data-warehouse/         # Redshift cluster and secrets (4 resources)
│   ├── data-processing/        # AWS Glue job (1 resource)
│   ├── compute/               # Lambda functions (3 resources)
│   ├── workflow-orchestration/ # Step Functions (1 resource)
│   ├── event-management/      # EventBridge rules and targets (6 resources)
│   ├── logging/               # CloudWatch log groups (2 resources)
│   ├── iam-security/          # IAM roles, policies, attachments (12 resources)
│   ├── networking/            # VPC, subnets, security groups (7 resources)
│   └── utility/               # Utility resources (1 resource)
├── lambda_functions/           # Lambda function source code
│   ├── copyGitHubS3_lambda.py
│   ├── launchCovid19GlueJob_lambda.py
│   └── covid19GlueJobStatus_lambda.py
├── covid19-confirmed-test1_glue_job.py # Glue job script
├── README-EXECUTION-GUIDE.md   # Detailed execution instructions
├── MODULE-EXECUTION-CHEATSHEET.md # Quick reference commands
└── README-MODULAR.md          # Modular architecture documentation
```

## Key Features

- **Modular Architecture**: 10 distinct modules for better organization and selective deployment
- **Postfix Naming Convention**: Uses random postfix for unique resource names
- **Architecture Alignment**: Resource names match the architecture diagram
- **Safe Redeployment**: Can be run multiple times safely
- **Complete Pipeline**: End-to-end data processing workflow
- **Monitoring**: Built-in status checking and error handling
- **Dynamic Resource References**: No hardcoded values, all resources reference each other dynamically
- **Meaningful EventBridge Sources**: Custom event patterns for better pipeline coordination
- **Selective Deployment**: Deploy only the modules you need

## Module Control Variables

Control which modules are deployed:

```bash
# Available variables (all default to true)
enable_data_storage = true
enable_networking = true
enable_iam_security = true
enable_data_warehouse = true
enable_data_processing = true
enable_compute = true
enable_event_management = true
enable_logging = true
enable_workflow_orchestration = true
enable_utility = true
```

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
- See [Execution Guide](README-EXECUTION-GUIDE.md) for detailed troubleshooting

## Cleanup

To destroy all resources:
```bash
terraform destroy
```
Type `yes` when prompted to confirm.

## Advanced Usage

For detailed execution strategies, module-by-module deployment, and advanced configurations, see:
- [Complete Execution Guide](README-EXECUTION-GUIDE.md)
- [Quick Reference Cheat Sheet](MODULE-EXECUTION-CHEATSHEET.md)
- [Modular Architecture Details](README-MODULAR.md)
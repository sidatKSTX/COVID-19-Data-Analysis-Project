# COVID-19 Analysis Pipeline - Modular Terraform Architecture

This project has been modularized into 10 distinct modules for better organization, maintainability, and selective deployment.

## Module Structure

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
└── utility/              # Utility resources (0 resources - random_id in main.tf)
```

## Total Resources: 49
- **Data Storage**: 12 resources (S3 bucket + 10 folders + 1 script)
- **Data Warehouse**: 4 resources (Redshift cluster, subnet group, secrets)
- **Data Processing**: 1 resource (Glue job)
- **Compute**: 3 resources (Lambda functions)
- **Workflow Orchestration**: 1 resource (Step Functions)
- **Event Management**: 6 resources (EventBridge rules, targets, permissions)
- **Logging**: 2 resources (CloudWatch log groups)
- **IAM/Security**: 12 resources (roles, policies, attachments)
- **Networking**: 7 resources (VPC, subnet, IGW, routes, security group)
- **Utility**: 1 resource (random_id in main.tf)

## Module Control

You can control which modules to deploy by setting variables in `modules.tf`:

```hcl
# Deploy only data storage and processing
terraform apply -var="enable_data_warehouse=false" -var="enable_networking=false"

# Deploy everything (default)
terraform apply
```

### Available Control Variables:
- `enable_data_storage` (default: true)
- `enable_networking` (default: true)
- `enable_iam_security` (default: true)
- `enable_data_warehouse` (default: true)
- `enable_data_processing` (default: true)
- `enable_compute` (default: true)
- `enable_event_management` (default: true)
- `enable_logging` (default: true)
- `enable_workflow_orchestration` (default: true)
- `enable_utility` (default: true)

## Deployment Options

### Full Deployment (All 49 resources)
```bash
terraform init
terraform plan
terraform apply
```

### Selective Deployment Examples

#### Data Pipeline Only (No Redshift)
```bash
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false"
```

#### Core Infrastructure Only
```bash
terraform apply \
  -var="enable_workflow_orchestration=false" \
  -var="enable_event_management=false"
```

#### Development Environment (Minimal)
```bash
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false" \
  -var="enable_event_management=false" \
  -var="enable_workflow_orchestration=false"
```

## Module Dependencies

The modules have the following dependencies:
- **IAM Security** → Required by most other modules
- **Networking** → Required by Data Warehouse
- **Data Storage** → Required by Data Processing and Compute
- **Data Processing** → Required by Workflow Orchestration
- **Compute** → Required by Event Management and Workflow Orchestration
- **Data Warehouse** → Required by Workflow Orchestration

## Benefits of Modular Architecture

1. **Selective Deployment**: Deploy only what you need
2. **Better Organization**: Resources grouped by function
3. **Easier Maintenance**: Isolated changes per module
4. **Reusability**: Modules can be reused across environments
5. **Cost Control**: Deploy only necessary resources
6. **Testing**: Test individual components separately
7. **Security**: Granular control over resource creation

## Migration from Monolithic Structure

The modular structure maintains 100% compatibility with the original deployment:
- Same 49 resources created
- Same resource names and configurations
- Same outputs and functionality
- No breaking changes

## Quick Start

```bash
# Clone and navigate
cd COVID-19-Data-Analysis-Project

# Switch to modular branch
git checkout final

# Initialize and deploy
terraform init
terraform plan  # Verify 49 resources
terraform apply

# Run pipeline
aws stepfunctions start-execution \
  --state-machine-arn $(terraform output -raw step_functions_advanced_arn) \
  --name execution-$(date +%s)
```

## Troubleshooting

If you encounter dependency issues:
1. Ensure required modules are enabled
2. Check module dependencies in main.tf
3. Run `terraform init` after module changes
4. Use `terraform plan` to verify resource count

The modular architecture ensures the same reliable, production-ready COVID-19 data analysis pipeline with enhanced flexibility and maintainability.

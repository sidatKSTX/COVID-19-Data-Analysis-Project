# COVID-19 Analysis Pipeline - Terraform Execution Guide

This guide provides detailed instructions for executing Terraform modules individually, by groups, and as a complete deployment.

## 📋 Module Overview

| Module | Resources | Category | Dependencies |
|--------|-----------|----------|--------------|
| **data-storage** | 12 | Core | None |
| **networking** | 7 | Infrastructure | None |
| **iam-security** | 12 | Security | data-processing, data-warehouse |
| **data-warehouse** | 4 | Storage | networking, iam-security |
| **data-processing** | 1 | Processing | data-storage, iam-security |
| **compute** | 3 | Processing | data-storage, iam-security |
| **event-management** | 6 | Orchestration | compute |
| **logging** | 2 | Monitoring | None |
| **workflow-orchestration** | 1 | Orchestration | All above |
| **utility** | 1 | Support | None |

**Total: 49 Resources**

## 🚀 Execution Methods

### Method 1: Complete Deployment (All Modules)

Deploy all 49 resources at once:

```bash
# Initialize Terraform
terraform init

# Plan deployment (verify 49 resources)
terraform plan

# Deploy everything
terraform apply

# Verify deployment
terraform output
```

### Method 2: Individual Module Execution

Execute modules one by one with precise control:

#### Step 1: Core Infrastructure
```bash
# Deploy utility (random ID generation)
terraform apply -target="random_id.resource_suffix"

# Deploy data storage (S3 bucket and folders)
terraform apply -target="module.data_storage[0]"

# Deploy networking (VPC, subnets, security groups)
terraform apply -target="module.networking[0]"
```

#### Step 2: Security Layer
```bash
# Deploy IAM roles and policies
terraform apply -target="module.iam_security[0]"
```

#### Step 3: Data Services
```bash
# Deploy data processing (Glue job)
terraform apply -target="module.data_processing[0]"

# Deploy data warehouse (Redshift cluster)
terraform apply -target="module.data_warehouse[0]"
```

#### Step 4: Compute Layer
```bash
# Deploy Lambda functions
terraform apply -target="module.compute[0]"
```

#### Step 5: Orchestration & Monitoring
```bash
# Deploy logging (CloudWatch log groups)
terraform apply -target="module.logging[0]"

# Deploy event management (EventBridge)
terraform apply -target="module.event_management[0]"

# Deploy workflow orchestration (Step Functions)
terraform apply -target="module.workflow_orchestration[0]"
```

### Method 3: Group-Based Execution

Execute modules by logical groups:

#### Group A: Foundation (20 resources)
```bash
terraform apply \
  -target="random_id.resource_suffix" \
  -target="module.data_storage[0]" \
  -target="module.networking[0]"
```

#### Group B: Security & IAM (12 resources)
```bash
terraform apply -target="module.iam_security[0]"
```

#### Group C: Data Layer (5 resources)
```bash
terraform apply \
  -target="module.data_processing[0]" \
  -target="module.data_warehouse[0]"
```

#### Group D: Compute & Processing (3 resources)
```bash
terraform apply -target="module.compute[0]"
```

#### Group E: Orchestration & Monitoring (9 resources)
```bash
terraform apply \
  -target="module.logging[0]" \
  -target="module.event_management[0]" \
  -target="module.workflow_orchestration[0]"
```

### Method 4: Selective Module Deployment

Deploy only specific modules using variables:

#### Minimal Deployment (Data Pipeline Only)
```bash
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false" \
  -var="enable_event_management=false" \
  -var="enable_workflow_orchestration=false"
```

#### Development Environment
```bash
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false"
```

#### Production Environment (All modules)
```bash
terraform apply  # All variables default to true
```

## 🎯 Execution Strategies

### Strategy 1: Risk-Averse (Safest)
Execute modules individually with validation at each step:

```bash
# Step 1: Foundation
terraform apply -target="random_id.resource_suffix"
terraform apply -target="module.data_storage[0]"
terraform plan  # Verify state

# Step 2: Infrastructure
terraform apply -target="module.networking[0]"
terraform plan  # Verify state

# Step 3: Security
terraform apply -target="module.iam_security[0]"
terraform plan  # Verify state

# Continue with remaining modules...
```

### Strategy 2: Balanced (Recommended)
Execute by logical groups with validation:

```bash
# Foundation Group
terraform apply \
  -target="random_id.resource_suffix" \
  -target="module.data_storage[0]" \
  -target="module.networking[0]"

# Security Group
terraform apply -target="module.iam_security[0]"

# Data Group
terraform apply \
  -target="module.data_processing[0]" \
  -target="module.data_warehouse[0]"

# Compute Group
terraform apply -target="module.compute[0]"

# Orchestration Group
terraform apply \
  -target="module.logging[0]" \
  -target="module.event_management[0]" \
  -target="module.workflow_orchestration[0]"
```

### Strategy 3: Fast Track (Experienced Users)
Deploy everything at once:

```bash
terraform init
terraform apply
```

## 🔧 Module Control Variables

Control which modules are deployed:

```bash
# Create terraform.tfvars file
cat > terraform.tfvars << EOF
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
EOF

# Deploy with custom configuration
terraform apply -var-file="terraform.tfvars"
```

## 📊 Validation Commands

### Verify Resource Count
```bash
# Check planned resources
terraform plan | grep "# " | grep -v "unchanged attribute hidden" | wc -l

# Should output: 49 (for full deployment)
```

### Verify Module Status
```bash
# Check specific module
terraform plan -target="module.data_storage[0]"

# Check multiple modules
terraform plan \
  -target="module.data_storage[0]" \
  -target="module.networking[0]"
```

### Verify Outputs
```bash
# All outputs
terraform output

# Specific output
terraform output s3_bucket_name
terraform output step_functions_advanced_arn
```

## 🚨 Troubleshooting

### Common Issues and Solutions

#### Issue: Module Dependencies
```bash
# Error: Resource depends on another module
# Solution: Deploy dependencies first
terraform apply -target="module.iam_security[0]"  # Deploy IAM first
terraform apply -target="module.data_warehouse[0]"  # Then Redshift
```

#### Issue: Resource Count Mismatch
```bash
# Check what's planned
terraform plan | grep "will be created" | wc -l

# If count is wrong, check module variables
terraform plan -var="enable_data_warehouse=true"
```

#### Issue: State Inconsistency
```bash
# Refresh state
terraform refresh

# Re-plan
terraform plan
```

## 🎮 Interactive Execution Examples

### Example 1: Step-by-Step with Validation
```bash
#!/bin/bash
echo "🚀 Starting COVID-19 Pipeline Deployment"

echo "Step 1: Foundation (20 resources)"
terraform apply -target="random_id.resource_suffix" -target="module.data_storage[0]" -target="module.networking[0]" -auto-approve
echo "✅ Foundation deployed"

echo "Step 2: Security (12 resources)"
terraform apply -target="module.iam_security[0]" -auto-approve
echo "✅ Security deployed"

echo "Step 3: Data Layer (5 resources)"
terraform apply -target="module.data_processing[0]" -target="module.data_warehouse[0]" -auto-approve
echo "✅ Data layer deployed"

echo "Step 4: Compute (3 resources)"
terraform apply -target="module.compute[0]" -auto-approve
echo "✅ Compute deployed"

echo "Step 5: Orchestration (9 resources)"
terraform apply -target="module.logging[0]" -target="module.event_management[0]" -target="module.workflow_orchestration[0]" -auto-approve
echo "✅ Orchestration deployed"

echo "🎉 All 49 resources deployed successfully!"
terraform output
```

### Example 2: Selective Deployment Script
```bash
#!/bin/bash
echo "🎯 Selective Deployment Options"
echo "1. Full deployment (49 resources)"
echo "2. Development (minimal resources)"
echo "3. Data pipeline only"
echo "4. Custom selection"

read -p "Choose option (1-4): " choice

case $choice in
  1)
    terraform apply
    ;;
  2)
    terraform apply \
      -var="enable_data_warehouse=false" \
      -var="enable_networking=false"
    ;;
  3)
    terraform apply \
      -var="enable_data_warehouse=false" \
      -var="enable_networking=false" \
      -var="enable_event_management=false" \
      -var="enable_workflow_orchestration=false"
    ;;
  4)
    echo "Edit terraform.tfvars and run: terraform apply -var-file=terraform.tfvars"
    ;;
esac
```

## 📈 Resource Monitoring

### Track Deployment Progress
```bash
# Before deployment
terraform plan | grep "will be created" | wc -l

# During deployment (in another terminal)
watch -n 5 'aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=covid19-analysis | jq ".ResourceTagMappingList | length"'

# After deployment
terraform output deployment_instructions
```

## 🔄 Pipeline Execution

After successful deployment, run the pipeline:

```bash
# Get Step Functions ARN
STEP_FUNCTION_ARN=$(terraform output -raw step_functions_advanced_arn)

# Execute pipeline
aws stepfunctions start-execution \
  --state-machine-arn $STEP_FUNCTION_ARN \
  --name execution-$(date +%s) \
  --input '{}'

# Monitor execution
aws stepfunctions list-executions --state-machine-arn $STEP_FUNCTION_ARN
```

## 🧹 Cleanup

### Destroy by Groups (Reverse Order)
```bash
# Orchestration first
terraform destroy -target="module.workflow_orchestration[0]" -target="module.event_management[0]" -target="module.logging[0]"

# Compute
terraform destroy -target="module.compute[0]"

# Data layer
terraform destroy -target="module.data_warehouse[0]" -target="module.data_processing[0]"

# Security
terraform destroy -target="module.iam_security[0]"

# Infrastructure
terraform destroy -target="module.networking[0]" -target="module.data_storage[0]"

# Utility
terraform destroy -target="random_id.resource_suffix"
```

### Complete Cleanup
```bash
terraform destroy
```

---

## 📚 Quick Reference

| Command | Purpose |
|---------|---------|
| `terraform init` | Initialize modules |
| `terraform plan` | Preview changes |
| `terraform apply` | Deploy resources |
| `terraform apply -target="module.name[0]"` | Deploy specific module |
| `terraform output` | Show outputs |
| `terraform destroy` | Remove all resources |

**Remember**: Always run `terraform plan` before `terraform apply` to verify your changes!

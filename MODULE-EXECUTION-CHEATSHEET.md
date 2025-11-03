# 🚀 COVID-19 Pipeline - Module Execution Cheat Sheet

## Quick Commands

### 🎯 Individual Modules (One by One)
```bash
# 1. Utility (1 resource)
terraform apply -target="random_id.resource_suffix"

# 2. Data Storage (12 resources)
terraform apply -target="module.data_storage[0]"

# 3. Networking (7 resources)
terraform apply -target="module.networking[0]"

# 4. IAM Security (12 resources)
terraform apply -target="module.iam_security[0]"

# 5. Data Processing (1 resource)
terraform apply -target="module.data_processing[0]"

# 6. Data Warehouse (4 resources)
terraform apply -target="module.data_warehouse[0]"

# 7. Compute (3 resources)
terraform apply -target="module.compute[0]"

# 8. Logging (2 resources)
terraform apply -target="module.logging[0]"

# 9. Event Management (6 resources)
terraform apply -target="module.event_management[0]"

# 10. Workflow Orchestration (1 resource)
terraform apply -target="module.workflow_orchestration[0]"
```

### 🏗️ Group Execution (Logical Groups)
```bash
# Foundation Group (20 resources)
terraform apply \
  -target="random_id.resource_suffix" \
  -target="module.data_storage[0]" \
  -target="module.networking[0]"

# Security Group (12 resources)
terraform apply -target="module.iam_security[0]"

# Data Layer Group (5 resources)
terraform apply \
  -target="module.data_processing[0]" \
  -target="module.data_warehouse[0]"

# Compute Group (3 resources)
terraform apply -target="module.compute[0]"

# Orchestration Group (9 resources)
terraform apply \
  -target="module.logging[0]" \
  -target="module.event_management[0]" \
  -target="module.workflow_orchestration[0]"
```

### 🎛️ Selective Deployment (Variable Control)
```bash
# Minimal (Data Pipeline Only)
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false" \
  -var="enable_event_management=false" \
  -var="enable_workflow_orchestration=false"

# Development Environment
terraform apply \
  -var="enable_data_warehouse=false" \
  -var="enable_networking=false"

# Production (All Modules)
terraform apply  # All enabled by default
```

## 📊 Resource Count by Module

| Module | Resources | Command |
|--------|-----------|---------|
| data-storage | 12 | `terraform apply -target="module.data_storage[0]"` |
| networking | 7 | `terraform apply -target="module.networking[0]"` |
| iam-security | 12 | `terraform apply -target="module.iam_security[0]"` |
| data-warehouse | 4 | `terraform apply -target="module.data_warehouse[0]"` |
| data-processing | 1 | `terraform apply -target="module.data_processing[0]"` |
| compute | 3 | `terraform apply -target="module.compute[0]"` |
| event-management | 6 | `terraform apply -target="module.event_management[0]"` |
| logging | 2 | `terraform apply -target="module.logging[0]"` |
| workflow-orchestration | 1 | `terraform apply -target="module.workflow_orchestration[0]"` |
| utility | 1 | `terraform apply -target="random_id.resource_suffix"` |
| **TOTAL** | **49** | `terraform apply` |

## 🔄 Execution Order (Dependencies)

### Safe Order (Recommended)
1. **utility** → random_id (no dependencies)
2. **data-storage** → S3 bucket (no dependencies)
3. **networking** → VPC, subnets (no dependencies)
4. **iam-security** → IAM roles (needs data-processing, data-warehouse ARNs)
5. **data-processing** → Glue job (needs data-storage, iam-security)
6. **data-warehouse** → Redshift (needs networking, iam-security)
7. **compute** → Lambda functions (needs data-storage, iam-security)
8. **logging** → CloudWatch logs (no dependencies)
9. **event-management** → EventBridge (needs compute)
10. **workflow-orchestration** → Step Functions (needs all above)

### Parallel Execution Groups
```bash
# Group 1 (Can run in parallel)
terraform apply -target="random_id.resource_suffix" &
terraform apply -target="module.data_storage[0]" &
terraform apply -target="module.networking[0]" &
terraform apply -target="module.logging[0]" &
wait

# Group 2 (After Group 1)
terraform apply -target="module.iam_security[0]"

# Group 3 (After Group 2)
terraform apply -target="module.data_processing[0]" &
terraform apply -target="module.data_warehouse[0]" &
terraform apply -target="module.compute[0]" &
wait

# Group 4 (After Group 3)
terraform apply -target="module.event_management[0]"

# Group 5 (After Group 4)
terraform apply -target="module.workflow_orchestration[0]"
```

## 🚨 Quick Validation
```bash
# Check resource count
terraform plan | grep "will be created" | wc -l  # Should be 49

# Check specific module
terraform plan -target="module.data_storage[0]"  # Should be 12

# Verify outputs
terraform output s3_bucket_name
terraform output step_functions_advanced_arn
```

## 🧹 Quick Cleanup (Reverse Order)
```bash
terraform destroy -target="module.workflow_orchestration[0]"
terraform destroy -target="module.event_management[0]"
terraform destroy -target="module.logging[0]"
terraform destroy -target="module.compute[0]"
terraform destroy -target="module.data_warehouse[0]"
terraform destroy -target="module.data_processing[0]"
terraform destroy -target="module.iam_security[0]"
terraform destroy -target="module.networking[0]"
terraform destroy -target="module.data_storage[0]"
terraform destroy -target="random_id.resource_suffix"
```

## 🎮 One-Liner Scripts

### Deploy Everything
```bash
terraform init && terraform plan && terraform apply
```

### Deploy Foundation Only
```bash
terraform apply -target="random_id.resource_suffix" -target="module.data_storage[0]" -target="module.networking[0]" -auto-approve
```

### Deploy Data Pipeline (No Redshift)
```bash
terraform apply -var="enable_data_warehouse=false" -var="enable_networking=false" -auto-approve
```

### Check Status
```bash
terraform plan | grep -E "(will be created|will be destroyed|will be updated)" | wc -l
```

---
**💡 Pro Tip**: Always run `terraform plan` before `terraform apply` to preview changes!

# Module Control Configuration
# Set to false to disable specific modules

variable "enable_data_storage" {
  description = "Enable data storage module (S3)"
  type        = bool
  default     = true
}

variable "enable_networking" {
  description = "Enable networking module (VPC, Subnets, etc.)"
  type        = bool
  default     = true
}

variable "enable_iam_security" {
  description = "Enable IAM security module"
  type        = bool
  default     = true
}

variable "enable_data_warehouse" {
  description = "Enable data warehouse module (Redshift)"
  type        = bool
  default     = true
}

variable "enable_data_processing" {
  description = "Enable data processing module (Glue)"
  type        = bool
  default     = true
}

variable "enable_compute" {
  description = "Enable compute module (Lambda functions)"
  type        = bool
  default     = true
}

variable "enable_event_management" {
  description = "Enable event management module (EventBridge)"
  type        = bool
  default     = true
}

variable "enable_logging" {
  description = "Enable logging module (CloudWatch)"
  type        = bool
  default     = true
}

variable "enable_workflow_orchestration" {
  description = "Enable workflow orchestration module (Step Functions)"
  type        = bool
  default     = true
}

variable "enable_utility" {
  description = "Enable utility module"
  type        = bool
  default     = true
}

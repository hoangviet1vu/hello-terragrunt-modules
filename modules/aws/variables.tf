variable "tenant_name" {
  type        = string
  description = "Tenant identifier. Lowercase alphanumeric and hyphens only, 1-32 chars."

  validation {
    condition     = length(var.tenant_name) >= 1 && length(var.tenant_name) <= 32
    error_message = "tenant_name must be between 1 and 32 characters."
  }

  validation {
    condition     = can(regex("^[a-z0-9-]+$", lower(var.tenant_name)))
    error_message = "tenant_name must contain only lowercase letters, numbers, or hyphens after case normalization."
  }

  validation {
    condition     = trimspace(var.tenant_name) != ""
    error_message = "tenant_name must not be empty or whitespace-only."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment. Lowercase alphanumeric and hyphens only, 1-12 chars."

  validation {
    condition     = length(var.environment) >= 1 && length(var.environment) <= 12
    error_message = "environment must be between 1 and 12 characters."
  }

  validation {
    condition     = can(regex("^[a-z0-9-]+$", lower(var.environment)))
    error_message = "environment must contain only lowercase letters, numbers, or hyphens after case normalization."
  }

  validation {
    condition     = trimspace(var.environment) != ""
    error_message = "environment must not be empty or whitespace-only."
  }
}

variable "enable_dynamodb" {
  type        = bool
  description = "Whether to create the DynamoDB table."
  default     = false
}

variable "enable_ecr" {
  type        = bool
  description = "Whether to create the ECR repository."
  default     = false
}

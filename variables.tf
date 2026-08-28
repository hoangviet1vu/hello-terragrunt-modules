variable "tenant_name" {
  type        = string
  description = "Tenant identifier used as prefix in resource names."
}

variable "environment" {
  type        = string
  description = "Deployment environment (e.g., dev, test, prod)."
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

variable "enable_snowflake" {
  type        = bool
  description = "Whether to create the Snowflake resources (warehouse, database, role, and grant)."
  default     = false
}

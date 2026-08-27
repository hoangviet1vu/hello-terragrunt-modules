variable "tenant_name" {
  type        = string
  description = "Tenant identifier used as prefix in resource names."
}

variable "environment" {
  type        = string
  description = "Deployment environment (e.g., dev, test, prod)."
}

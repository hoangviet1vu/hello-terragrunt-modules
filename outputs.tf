output "s3_bucket_name" {
  description = "The name of the S3 bucket."
  value       = module.aws.s3_bucket_name
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket."
  value       = module.aws.s3_bucket_arn
}

output "dynamodb_table_name" {
  description = "The name of the DynamoDB table (null if disabled)."
  value       = module.aws.dynamodb_table_name
}

output "dynamodb_table_arn" {
  description = "The ARN of the DynamoDB table (null if disabled)."
  value       = module.aws.dynamodb_table_arn
}

output "ecr_repository_url" {
  description = "The URL of the ECR repository (null if disabled)."
  value       = module.aws.ecr_repository_url
}

output "ecr_repository_arn" {
  description = "The ARN of the ECR repository (null if disabled)."
  value       = module.aws.ecr_repository_arn
}

output "snowflake_warehouse_name" {
  description = "The name of the Snowflake warehouse (null if disabled)."
  value       = module.snowflake.warehouse_name
}

output "snowflake_database_name" {
  description = "The name of the Snowflake database (null if disabled)."
  value       = module.snowflake.database_name
}

output "snowflake_role_name" {
  description = "The name of the Snowflake account role (null if disabled)."
  value       = module.snowflake.role_name
}

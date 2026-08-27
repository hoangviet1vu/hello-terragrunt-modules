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

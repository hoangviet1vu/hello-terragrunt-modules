output "s3_bucket_name" {
  description = "The name (ID) of the S3 bucket."
  value       = aws_s3_bucket.this.id
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket."
  value       = aws_s3_bucket.this.arn
}

output "dynamodb_table_name" {
  description = "The name of the DynamoDB table (null if disabled)."
  value       = try(aws_dynamodb_table.this[0].name, null)
}

output "dynamodb_table_arn" {
  description = "The ARN of the DynamoDB table (null if disabled)."
  value       = try(aws_dynamodb_table.this[0].arn, null)
}

output "ecr_repository_url" {
  description = "The URL of the ECR repository (null if disabled)."
  value       = try(aws_ecr_repository.this[0].repository_url, null)
}

output "ecr_repository_arn" {
  description = "The ARN of the ECR repository (null if disabled)."
  value       = try(aws_ecr_repository.this[0].arn, null)
}

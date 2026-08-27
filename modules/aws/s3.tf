locals {
  bucket_name = lower("${var.tenant_name}-${var.environment}-bucket")
}

# Validate combined bucket name length
resource "terraform_data" "bucket_name_length_check" {
  lifecycle {
    precondition {
      condition     = length(local.bucket_name) <= 63
      error_message = "Combined bucket name '${local.bucket_name}' exceeds 63 characters."
    }
  }
}

resource "aws_s3_bucket" "this" {
  bucket = local.bucket_name

  tags = {
    Tenant      = var.tenant_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}

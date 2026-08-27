# tests/s3_security.tftest.hcl

# Test security configuration of the S3 bucket
run "public_access_block_enabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls == true
    error_message = "block_public_acls should be true"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.ignore_public_acls == true
    error_message = "ignore_public_acls should be true"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_policy == true
    error_message = "block_public_policy should be true"
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.restrict_public_buckets == true
    error_message = "restrict_public_buckets should be true"
  }
}

run "encryption_uses_aes256" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.this.rule[*].apply_server_side_encryption_by_default[0].sse_algorithm) == "AES256"
    error_message = "SSE algorithm should be AES256"
  }
}

run "versioning_enabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning status should be Enabled"
  }
}

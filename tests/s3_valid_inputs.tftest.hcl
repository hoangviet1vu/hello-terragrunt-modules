# tests/s3_valid_inputs.tftest.hcl
#
# Validates Requirements: 1.1, 1.2, 6.1, 6.2, 6.3
# - Valid inputs produce correct lowercase bucket name
# - Mixed-case inputs are normalized to lowercase
# - Tags are correctly applied (Tenant, Environment, ManagedBy)

# Test 1: Valid lowercase inputs produce correct bucket name
run "valid_lowercase_inputs" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = aws_s3_bucket.this.bucket == "acme-dev-bucket"
    error_message = "Expected bucket name 'acme-dev-bucket', got '${aws_s3_bucket.this.bucket}'"
  }
}

# Test 2: Mixed-case inputs are normalized to lowercase
run "mixed_case_normalized" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "AcMe"
    environment = "DeV"
  }

  assert {
    condition     = aws_s3_bucket.this.bucket == "acme-dev-bucket"
    error_message = "Expected bucket name 'acme-dev-bucket' after normalization, got '${aws_s3_bucket.this.bucket}'"
  }
}

# Test 3: Tags are correctly applied
run "tags_applied" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "prod"
  }

  assert {
    condition     = aws_s3_bucket.this.tags["Tenant"] == "acme"
    error_message = "Tenant tag not set correctly"
  }

  assert {
    condition     = aws_s3_bucket.this.tags["Environment"] == "prod"
    error_message = "Environment tag not set correctly"
  }

  assert {
    condition     = aws_s3_bucket.this.tags["ManagedBy"] == "terraform"
    error_message = "ManagedBy tag not set correctly"
  }
}

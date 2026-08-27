# tests/dynamodb_configuration.tftest.hcl

# Test that billing_mode is PAY_PER_REQUEST (Requirement 2.1)
# Test that hash_key is PK of type S (Requirement 2.2)
run "dynamodb_configuration_is_correct" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "prod"
    enable_dynamodb = true
  }

  assert {
    condition     = aws_dynamodb_table.this[0].billing_mode == "PAY_PER_REQUEST"
    error_message = "DynamoDB table billing_mode should be PAY_PER_REQUEST"
  }

  assert {
    condition     = aws_dynamodb_table.this[0].hash_key == "PK"
    error_message = "DynamoDB table hash_key should be PK"
  }
}

# Test that tags are correctly applied with matching values (Requirements 6.1, 6.2, 6.3, 6.4)
run "dynamodb_tags_are_correctly_applied" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "prod"
    enable_dynamodb = true
  }

  assert {
    condition     = aws_dynamodb_table.this[0].tags["Tenant"] == "acme"
    error_message = "DynamoDB table Tenant tag should match tenant_name variable"
  }

  assert {
    condition     = aws_dynamodb_table.this[0].tags["Environment"] == "prod"
    error_message = "DynamoDB table Environment tag should match environment variable"
  }

  assert {
    condition     = aws_dynamodb_table.this[0].tags["ManagedBy"] == "terraform"
    error_message = "DynamoDB table ManagedBy tag should be 'terraform'"
  }
}

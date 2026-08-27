# tests/dynamodb_conditional_creation.tftest.hcl

# Test that enable_dynamodb = true creates a DynamoDB table (Requirement 1.1)
run "dynamodb_created_when_enabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "dev"
    enable_dynamodb = true
  }

  assert {
    condition     = length(aws_dynamodb_table.this) == 1
    error_message = "DynamoDB table should be created when enable_dynamodb is true"
  }
}

# Test that enable_dynamodb = false produces no DynamoDB resources (Requirement 1.3)
run "dynamodb_not_created_when_disabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "dev"
    enable_dynamodb = false
  }

  assert {
    condition     = length(aws_dynamodb_table.this) == 0
    error_message = "DynamoDB table should not be created when enable_dynamodb is false"
  }
}

# Test that enable_dynamodb defaults to false when not provided (Requirement 1.4)
run "dynamodb_defaults_to_disabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = length(aws_dynamodb_table.this) == 0
    error_message = "DynamoDB table should not be created when enable_dynamodb is not provided (defaults to false)"
  }
}

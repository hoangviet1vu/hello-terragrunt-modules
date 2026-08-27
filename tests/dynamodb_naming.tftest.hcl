# tests/dynamodb_naming.tftest.hcl

# Test DynamoDB table naming convention (Requirements 1.1, 1.2, 1.6, 2.3)

run "valid_inputs_produce_correct_name" {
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
    condition     = aws_dynamodb_table.this[0].name == "acme-prod-dtbl"
    error_message = "DynamoDB table name should be 'acme-prod-dtbl', got '${aws_dynamodb_table.this[0].name}'"
  }
}

run "mixed_case_inputs_are_lowercased" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "AcMe"
    environment     = "Prod"
    enable_dynamodb = true
  }

  assert {
    condition     = aws_dynamodb_table.this[0].name == "acme-prod-dtbl"
    error_message = "DynamoDB table name should be lowercased to 'acme-prod-dtbl', got '${aws_dynamodb_table.this[0].name}'"
  }
}

run "name_uses_correct_suffix" {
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
    condition     = can(regex("-dtbl$", aws_dynamodb_table.this[0].name))
    error_message = "DynamoDB table name must end with '-dtbl' suffix"
  }
}

run "name_contains_only_valid_characters" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "tenant-01"
    environment     = "staging"
    enable_dynamodb = true
  }

  assert {
    condition     = can(regex("^[a-z0-9-]+$", aws_dynamodb_table.this[0].name))
    error_message = "DynamoDB table name must contain only lowercase letters, numbers, and hyphens"
  }

  assert {
    condition     = aws_dynamodb_table.this[0].name == "tenant-01-staging-dtbl"
    error_message = "DynamoDB table name should be 'tenant-01-staging-dtbl', got '${aws_dynamodb_table.this[0].name}'"
  }
}

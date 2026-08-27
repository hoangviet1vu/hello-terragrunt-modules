# tests/dynamodb_outputs.tftest.hcl

# Test DynamoDB outputs when enabled (Requirement 4.1, 4.2)
run "outputs_non_null_when_enabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "prod"
    enable_dynamodb = true
  }

  # When DynamoDB is enabled, the resource should exist so outputs will be non-null after apply
  assert {
    condition     = length(aws_dynamodb_table.this) == 1
    error_message = "DynamoDB table resource should exist when enable_dynamodb is true, ensuring outputs are non-null after apply."
  }
}

# Test DynamoDB outputs are null when disabled (Requirement 4.3, 4.4)
run "outputs_null_when_disabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "prod"
    enable_dynamodb = false
  }

  assert {
    condition     = output.dynamodb_table_name == null
    error_message = "dynamodb_table_name should be null when enable_dynamodb is false."
  }

  assert {
    condition     = output.dynamodb_table_arn == null
    error_message = "dynamodb_table_arn should be null when enable_dynamodb is false."
  }
}

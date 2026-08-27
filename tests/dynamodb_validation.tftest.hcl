# tests/dynamodb_validation.tftest.hcl
# Validates: Requirements 1.6, 3.4

# Test 1: Empty tenant_name fails validation
run "empty_tenant_name_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = ""
    environment     = "dev"
    enable_dynamodb = true
  }

  expect_failures = [
    var.tenant_name,
  ]
}

# Test 2: Whitespace-only environment fails validation
run "whitespace_environment_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "   "
    enable_dynamodb = true
  }

  expect_failures = [
    var.environment,
  ]
}

# Test 3: Invalid characters in tenant_name fail validation
run "invalid_chars_tenant_name_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "my_tenant!"
    environment     = "dev"
    enable_dynamodb = true
  }

  expect_failures = [
    var.tenant_name,
  ]
}

# Test 4: Oversized tenant_name (33 chars) fails validation
run "oversized_tenant_name_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "abcdefghijklmnopqrstuvwxyz1234567"
    environment     = "dev"
    enable_dynamodb = true
  }

  expect_failures = [
    var.tenant_name,
  ]
}

# Test 5: Oversized environment (13 chars) fails validation
run "oversized_environment_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name     = "acme"
    environment     = "abcdefghijklm"
    enable_dynamodb = true
  }

  expect_failures = [
    var.environment,
  ]
}

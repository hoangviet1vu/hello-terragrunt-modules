# tests/s3_validation_errors.tftest.hcl
# Validates: Requirements 1.3, 1.4, 1.5, 3.4

# Test 1: Empty tenant_name fails validation
run "empty_tenant_name_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = ""
    environment = "dev"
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
    tenant_name = "acme"
    environment = "   "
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
    tenant_name = "my_tenant!"
    environment = "dev"
  }

  expect_failures = [
    var.tenant_name,
  ]
}

# Test 4: Invalid characters in environment fail validation
run "invalid_chars_environment_fails" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev@prod"
  }

  expect_failures = [
    var.environment,
  ]
}

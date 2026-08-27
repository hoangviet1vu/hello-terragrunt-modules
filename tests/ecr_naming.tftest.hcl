# tests/ecr_naming.tftest.hcl

# Test ECR repository naming convention (Requirements 2.1, 2.2, 2.4)

run "valid_inputs_produce_correct_name" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "prod"
    enable_ecr  = true
  }

  assert {
    condition     = aws_ecr_repository.this[0].name == "acme-prod-ecr"
    error_message = "ECR repository name should be 'acme-prod-ecr', got '${aws_ecr_repository.this[0].name}'"
  }
}

run "mixed_case_inputs_are_lowercased" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "AcMe"
    environment = "Prod"
    enable_ecr  = true
  }

  assert {
    condition     = aws_ecr_repository.this[0].name == "acme-prod-ecr"
    error_message = "ECR repository name should be lowercased to 'acme-prod-ecr', got '${aws_ecr_repository.this[0].name}'"
  }
}

run "name_contains_only_valid_characters" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "tenant-01"
    environment = "staging"
    enable_ecr  = true
  }

  assert {
    condition     = can(regex("^[a-z0-9-]+$", aws_ecr_repository.this[0].name))
    error_message = "ECR repository name must contain only lowercase letters, numbers, and hyphens"
  }

  assert {
    condition     = aws_ecr_repository.this[0].name == "tenant-01-staging-ecr"
    error_message = "ECR repository name should be 'tenant-01-staging-ecr', got '${aws_ecr_repository.this[0].name}'"
  }
}

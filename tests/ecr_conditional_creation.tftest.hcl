# tests/ecr_conditional_creation.tftest.hcl

# Test that enable_ecr = true creates an ECR repository (Requirement 1.1)
run "ecr_created_when_enabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
    enable_ecr  = true
  }

  assert {
    condition     = length(aws_ecr_repository.this) == 1
    error_message = "ECR repository should be created when enable_ecr is true"
  }
}

# Test that enable_ecr = false produces no ECR resources (Requirement 1.2)
run "ecr_not_created_when_disabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
    enable_ecr  = false
  }

  assert {
    condition     = length(aws_ecr_repository.this) == 0
    error_message = "ECR repository should not be created when enable_ecr is false"
  }
}

# Test that enable_ecr defaults to false when not provided (Requirement 1.3)
run "ecr_defaults_to_disabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = length(aws_ecr_repository.this) == 0
    error_message = "ECR repository should not be created when enable_ecr is not provided (defaults to false)"
  }
}

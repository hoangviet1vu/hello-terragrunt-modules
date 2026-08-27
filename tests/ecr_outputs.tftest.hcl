# tests/ecr_outputs.tftest.hcl

# Test ECR outputs when enabled (Requirement 6.1, 6.2)
run "outputs_non_null_when_enabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "prod"
    enable_ecr  = true
  }

  # When ECR is enabled, the resource should exist so outputs will be non-null after apply
  assert {
    condition     = length(aws_ecr_repository.this) == 1
    error_message = "ECR repository resource should exist when enable_ecr is true, ensuring outputs are non-null after apply."
  }
}

# Test ECR outputs are null when disabled (Requirement 6.3, 6.4)
run "outputs_null_when_disabled" {
  command = plan

  module {
    source = "./modules/aws"
  }

  variables {
    tenant_name = "acme"
    environment = "prod"
    enable_ecr  = false
  }

  assert {
    condition     = output.ecr_repository_url == null
    error_message = "ecr_repository_url should be null when enable_ecr is false."
  }

  assert {
    condition     = output.ecr_repository_arn == null
    error_message = "ecr_repository_arn should be null when enable_ecr is false."
  }
}

# tests/ecr_security.tftest.hcl

# Test tag immutability is set to IMMUTABLE (Requirement 5.1)
run "tag_immutability_is_immutable" {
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
    condition     = aws_ecr_repository.this[0].image_tag_mutability == "IMMUTABLE"
    error_message = "image_tag_mutability should be IMMUTABLE"
  }
}

# Test image scanning on push is enabled (Requirement 4.1)
run "scan_on_push_enabled" {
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
    condition     = aws_ecr_repository.this[0].image_scanning_configuration[0].scan_on_push == true
    error_message = "scan_on_push should be true"
  }
}

# Test encryption is set to AES256 (Requirement 7.1)
run "encryption_uses_aes256" {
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
    condition     = aws_ecr_repository.this[0].encryption_configuration[0].encryption_type == "AES256"
    error_message = "encryption_type should be AES256"
  }
}

# Test standard tags are correctly applied (Requirements 3.1, 3.2, 3.3)
run "tags_correctly_applied" {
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
    condition     = aws_ecr_repository.this[0].tags["Tenant"] == "acme"
    error_message = "Tenant tag should be 'acme'"
  }

  assert {
    condition     = aws_ecr_repository.this[0].tags["Environment"] == "dev"
    error_message = "Environment tag should be 'dev'"
  }

  assert {
    condition     = aws_ecr_repository.this[0].tags["ManagedBy"] == "terraform"
    error_message = "ManagedBy tag should be 'terraform'"
  }
}

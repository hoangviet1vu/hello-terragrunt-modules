locals {
  ecr_repository_name = lower("${var.tenant_name}-${var.environment}-ecr")
}

# Validate combined repository name length (ECR limit: 256 chars)
resource "terraform_data" "ecr_name_length_check" {
  count = var.enable_ecr ? 1 : 0

  lifecycle {
    precondition {
      condition     = length(local.ecr_repository_name) <= 256
      error_message = "Combined ECR repository name '${local.ecr_repository_name}' exceeds 256 characters (actual: ${length(local.ecr_repository_name)})."
    }
  }
}

resource "aws_ecr_repository" "this" {
  count = var.enable_ecr ? 1 : 0

  name                 = local.ecr_repository_name
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Tenant      = var.tenant_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# Design Document — ECR Module

## Overview

This design describes the implementation of a conditionally-provisioned AWS ECR repository within the `modules/aws/` submodule. The ECR resource follows the same patterns established by the existing DynamoDB resource: a feature flag (`enable_ecr`, default `false`) controls creation via `count`, the naming convention is `<tenant>-<env>-ecr` (lowercased), and outputs use the `try(...[0].attr, null)` pattern to safely return null when the resource is disabled.

The ECR repository enforces security best practices: image scanning on push, tag immutability, and AES256 encryption at rest. Standard tags (`Tenant`, `Environment`, `ManagedBy`) are applied for cost allocation and ownership tracing.

## Architecture

```mermaid
graph TD
    Consumer["Module Consumer (Terragrunt / root module)"]
    Root["Root Module — main.tf"]
    AWS["modules/aws/"]
    ECR["ecr.tf"]
    S3["s3.tf"]
    DDB["dynamodb.tf"]
    Vars["variables.tf"]
    Outs["outputs.tf"]

    Consumer --> Root
    Root --> AWS
    AWS --> ECR
    AWS --> S3
    AWS --> DDB
    AWS --> Vars
    AWS --> Outs
```

### File Layout (Changes Highlighted)

```
.
├── main.tf              # Root module: add enable_ecr passthrough
├── variables.tf         # Root: add enable_ecr variable
├── outputs.tf           # Root: add ecr_repository_url, ecr_repository_arn
├── version.tf           # Unchanged
└── modules/
    └── aws/
        ├── main.tf          # Unchanged (comment-only entry point)
        ├── s3.tf            # Unchanged
        ├── dynamodb.tf      # Unchanged
        ├── ecr.tf           # NEW — ECR repository resource
        ├── variables.tf     # Add enable_ecr variable
        └── outputs.tf       # Add ecr_repository_url, ecr_repository_arn
```

### Design Decisions

| Decision | Rationale |
|----------|-----------|
| `count = var.enable_ecr ? 1 : 0` | Mirrors DynamoDB pattern; enables clean conditional creation |
| `lower()` on repository name | Guarantees lowercase regardless of consumer input; ECR requires lowercase |
| `terraform_data` for name length check | Validates at plan time that combined name ≤ 256 chars (ECR limit) |
| `image_tag_mutability = "IMMUTABLE"` | Prevents silent tag overwrites; security best practice |
| `scan_on_push = true` | Detects vulnerabilities at push time; zero operational overhead |
| `encryption_type = "AES256"` | AWS-managed encryption; no KMS key management needed |
| Outputs via `try(...[0].attr, null)` | Returns null cleanly when ECR is disabled, matching DynamoDB pattern |

## Components and Interfaces

### Root Module Changes

**Root `variables.tf`** — Add:

```hcl
variable "enable_ecr" {
  type        = bool
  description = "Whether to create the ECR repository."
  default     = false
}
```

**Root `main.tf`** — Add `enable_ecr` passthrough:

```hcl
module "aws" {
  source          = "./modules/aws"
  tenant_name     = var.tenant_name
  environment     = var.environment
  enable_dynamodb = var.enable_dynamodb
  enable_ecr      = var.enable_ecr
}
```

**Root `outputs.tf`** — Add:

```hcl
output "ecr_repository_url" {
  description = "The URL of the ECR repository (null if disabled)."
  value       = module.aws.ecr_repository_url
}

output "ecr_repository_arn" {
  description = "The ARN of the ECR repository (null if disabled)."
  value       = module.aws.ecr_repository_arn
}
```

### AWS Submodule — Variable (`modules/aws/variables.tf`)

Add to existing file:

```hcl
variable "enable_ecr" {
  type        = bool
  description = "Whether to create the ECR repository."
  default     = false
}
```

### AWS Submodule — ECR Resource (`modules/aws/ecr.tf`)

```hcl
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
```

### AWS Submodule — Outputs (`modules/aws/outputs.tf`)

Add to existing file:

```hcl
output "ecr_repository_url" {
  description = "The URL of the ECR repository (null if disabled)."
  value       = try(aws_ecr_repository.this[0].repository_url, null)
}

output "ecr_repository_arn" {
  description = "The ARN of the ECR repository (null if disabled)."
  value       = try(aws_ecr_repository.this[0].arn, null)
}
```

## Data Models

This module manages a single logical resource — the ECR repository — with its inline configuration blocks. There is no application-level data model; the "data" is the Terraform state representation of the following AWS resource:

| Resource | Terraform Type | Key Attributes |
|----------|---------------|----------------|
| ECR Repository | `aws_ecr_repository` | `name`, `repository_url`, `arn`, `image_tag_mutability`, `tags` |
| Name Length Check | `terraform_data` | precondition on `local.ecr_repository_name` length |

### Naming Convention

```
<tenant_name>-<environment>-ecr
```

- All lowercase (enforced via `lower()`)
- Max 256 characters total (ECR repository name limit)
- `tenant_name`: 1–32 chars, `[a-z0-9-]`
- `environment`: 1–12 chars, `[a-z0-9-]`
- Suffix: `-ecr` (4 chars, including leading hyphen)

Worst-case length: 32 + 1 + 12 + 4 = 49 characters (well within the 256-char limit by design).

### Resource Configuration Summary

| Setting | Value | Source Requirement |
|---------|-------|-------------------|
| `image_tag_mutability` | `"IMMUTABLE"` | Req 5.1 |
| `scan_on_push` | `true` | Req 4.1 |
| `encryption_type` | `"AES256"` | Req 7.1 |
| Tag: `Tenant` | `var.tenant_name` | Req 3.1 |
| Tag: `Environment` | `var.environment` | Req 3.2 |
| Tag: `ManagedBy` | `"terraform"` | Req 3.3 |

## Error Handling

### Validation Errors (Plan-Time)

Input validation is handled by the existing `tenant_name` and `environment` variable validation blocks in `modules/aws/variables.tf`. The ECR module additionally validates the combined name length:

| Condition | Error Message | Requirement |
|-----------|---------------|-------------|
| `tenant_name` empty/whitespace | "tenant_name must not be empty or whitespace-only." | Existing validation |
| `tenant_name` invalid chars | "tenant_name must contain only lowercase letters, numbers, or hyphens..." | Existing validation |
| `tenant_name` length out of range | "tenant_name must be between 1 and 32 characters." | Existing validation |
| `environment` empty/whitespace | "environment must not be empty or whitespace-only." | Existing validation |
| `environment` invalid chars | "environment must contain only lowercase letters, numbers, or hyphens..." | Existing validation |
| `environment` length out of range | "environment must be between 1 and 12 characters." | Existing validation |
| Combined ECR name > 256 chars | "Combined ECR repository name '...' exceeds 256 characters (actual: N)." | Req 2.3 |

### Apply-Time Errors

These are not explicitly handled in the module since they come from the AWS API:

- Repository name already exists in the account/region (AWS returns `RepositoryAlreadyExistsException`)
- Insufficient IAM permissions (AWS returns `AccessDeniedException`)

The module does not attempt to suppress or wrap these — they surface as standard Terraform errors.

### Conditional Null Outputs

When `enable_ecr = false`:
- `ecr_repository_url` → `null`
- `ecr_repository_arn` → `null`

Consumers should handle null values appropriately (e.g., with `coalesce()` or conditional logic).

## Testing Strategy

### Why Property-Based Testing Does Not Apply

This feature is Infrastructure as Code (Terraform). PBT is not appropriate because:
- Terraform modules are declarative configuration, not functions with inputs/outputs
- There are no algorithmic transformations to test across randomized inputs
- The "behavior" is a plan/state diff, not a return value
- Testing AWS infrastructure requires plan inspection and integration tests, not property generation

Instead, the testing strategy uses **plan validation**, **static analysis**, and **integration tests**.

### Testing Layers

| Layer | Tool | What It Verifies |
|-------|------|-----------------|
| Formatting | `terraform fmt -recursive` | Code style consistency |
| Linting | `tflint --recursive` | Best practices, deprecated syntax, provider issues |
| Plan validation | `terraform plan` with varied inputs | Variables validate correctly, resources are planned |
| Unit/plan tests | `terraform test` (HCL test framework) | Module behavior against plan output |
| Integration tests | `terraform apply` in ephemeral environment | Actual AWS resources are created correctly |

### `terraform test` Cases

Terraform 1.6+ supports native `.tftest.hcl` files. Key test cases for the ECR module:

**Conditional creation (Requirement 1):**
1. `enable_ecr = true` — Assert ECR repository is planned for creation.
2. `enable_ecr = false` — Assert no ECR resources in plan.
3. `enable_ecr` not provided — Assert defaults to false, no ECR resources.

**Naming (Requirement 2):**
4. Valid inputs produce correct repo name — Provide `tenant_name = "acme"`, `environment = "prod"`, assert name is `acme-prod-ecr`.
5. Mixed-case inputs are lowercased — Provide `tenant_name = "AcMe"`, `environment = "Prod"`, assert name is `acme-prod-ecr`.
6. Name character validation — Assert name contains only `[a-z0-9-]`.

**Tagging (Requirement 3):**
7. Tags are applied when enabled — Assert planned ECR resource has `Tenant`, `Environment`, and `ManagedBy` tags.
8. Tag values match inputs — Assert `Tenant = var.tenant_name`, `Environment = var.environment`, `ManagedBy = "terraform"`.

**Image scanning (Requirement 4):**
9. `scan_on_push` is true — Assert scanning configuration is enabled in plan.

**Tag immutability (Requirement 5):**
10. `image_tag_mutability` is IMMUTABLE — Assert attribute value in plan.

**Outputs (Requirement 6):**
11. `ecr_repository_url` is non-null when enabled — Assert output is set after apply.
12. `ecr_repository_arn` is non-null when enabled — Assert output is set after apply.
13. Both outputs are null when disabled — Assert null outputs with `enable_ecr = false`.

**Encryption (Requirement 7):**
14. `encryption_type` is AES256 — Assert encryption configuration in plan.

### Integration Tests

Run in a disposable AWS account (or LocalStack):

1. `terraform apply` with `enable_ecr = true` succeeds.
2. The created repository has `scan_on_push = true` (verified via AWS CLI: `aws ecr describe-repositories`).
3. The repository has `imageTagMutability = "IMMUTABLE"`.
4. The repository has `encryptionConfiguration.encryptionType = "AES256"`.
5. The repository has correct tags.
6. The repository URL matches expected format: `<account_id>.dkr.ecr.<region>.amazonaws.com/<tenant>-<env>-ecr`.
7. `terraform apply` with `enable_ecr = false` produces no ECR resources.
8. `terraform destroy` cleans up all resources.

### CI Pipeline

```
terraform fmt -check -recursive
tflint --recursive
terraform test
```

Integration tests run on a separate schedule or on release tags only (to avoid AWS costs on every commit).

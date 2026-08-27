# Design Document — S3 Bucket Module

## Overview

This design describes the implementation of a reusable Terraform module that provisions an S3 bucket for each tenant-environment pair. The module lives under `modules/aws/` and follows the project's one-file-per-resource convention. A root module in `main.tf` composes the AWS submodule, passes through variables, and re-exposes outputs.

The S3 bucket is always created (no feature flag) and includes security best practices: public access blocking, server-side encryption (SSE-S3/AES256), and versioning enabled. Input validation ensures names conform to AWS S3 naming rules and the project's `<tenant>-<env>-bucket` convention.

## Architecture

```mermaid
graph TD
    Consumer["Module Consumer (Terragrunt / root module)"]
    Root["Root Module — main.tf"]
    AWS["modules/aws/"]
    S3["s3.tf"]
    Vars["variables.tf"]
    Outs["outputs.tf"]
    Version["version.tf"]

    Consumer --> Root
    Root --> AWS
    AWS --> S3
    AWS --> Vars
    AWS --> Outs
    Root --> Version
```

### File Layout

```
.
├── main.tf              # Root module: composes modules/aws, passes vars, exposes outputs
├── version.tf           # Terraform >= X.X and AWS provider version constraint
├── variables.tf         # Root-level variable declarations (tenant_name, environment)
├── outputs.tf           # Root-level output passthroughs
└── modules/
    └── aws/
        ├── s3.tf        # S3 bucket + public access block + encryption + versioning
        ├── variables.tf # tenant_name, environment with validation rules
        └── outputs.tf   # s3_bucket_name, s3_bucket_arn
```

### Design Decisions

| Decision | Rationale |
|----------|-----------|
| No `enable_s3` flag | S3 is always required per requirements; simplifies interface |
| Validation in variables | Catches invalid input at plan time rather than apply time |
| `lower()` on bucket name | Guarantees lowercase regardless of consumer input casing |
| Separate root variables.tf/outputs.tf | Keeps root module interface explicit and clear |
| Terraform `>=1.5` | Enables `validation` blocks with custom conditions and `check` blocks |
| AWS provider `~>5.0` | Current major version with full S3 resource support |

## Components and Interfaces

### Root Module (`main.tf`, `variables.tf`, `outputs.tf`, `version.tf`)

The root module acts as a thin passthrough that composes the AWS submodule.

**Root `variables.tf`:**

```hcl
variable "tenant_name" {
  type        = string
  description = "Tenant identifier used as prefix in resource names."
}

variable "environment" {
  type        = string
  description = "Deployment environment (e.g., dev, test, prod)."
}
```

**Root `main.tf`:**

```hcl
module "aws" {
  source      = "./modules/aws"
  tenant_name = var.tenant_name
  environment = var.environment
}
```

**Root `outputs.tf`:**

```hcl
output "s3_bucket_name" {
  description = "The name of the S3 bucket."
  value       = module.aws.s3_bucket_name
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket."
  value       = module.aws.s3_bucket_arn
}
```

**`version.tf`:**

```hcl
terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

### AWS Submodule — Variables (`modules/aws/variables.tf`)

```hcl
variable "tenant_name" {
  type        = string
  description = "Tenant identifier. Lowercase alphanumeric and hyphens only, 1-32 chars."

  validation {
    condition     = length(var.tenant_name) >= 1 && length(var.tenant_name) <= 32
    error_message = "tenant_name must be between 1 and 32 characters."
  }

  validation {
    condition     = can(regex("^[a-z0-9-]+$", lower(var.tenant_name)))
    error_message = "tenant_name must contain only lowercase letters, numbers, or hyphens after case normalization."
  }

  validation {
    condition     = trimspace(var.tenant_name) != ""
    error_message = "tenant_name must not be empty or whitespace-only."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment. Lowercase alphanumeric and hyphens only, 1-12 chars."

  validation {
    condition     = length(var.environment) >= 1 && length(var.environment) <= 12
    error_message = "environment must be between 1 and 12 characters."
  }

  validation {
    condition     = can(regex("^[a-z0-9-]+$", lower(var.environment)))
    error_message = "environment must contain only lowercase letters, numbers, or hyphens after case normalization."
  }

  validation {
    condition     = trimspace(var.environment) != ""
    error_message = "environment must not be empty or whitespace-only."
  }
}
```

### AWS Submodule — S3 Resources (`modules/aws/s3.tf`)

```hcl
locals {
  bucket_name = lower("${var.tenant_name}-${var.environment}-bucket")
}

# Validate combined bucket name length
resource "terraform_data" "bucket_name_length_check" {
  lifecycle {
    precondition {
      condition     = length(local.bucket_name) <= 63
      error_message = "Combined bucket name '${local.bucket_name}' exceeds 63 characters."
    }
  }
}

resource "aws_s3_bucket" "this" {
  bucket = local.bucket_name

  tags = {
    Tenant      = var.tenant_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}
```

### AWS Submodule — Outputs (`modules/aws/outputs.tf`)

```hcl
output "s3_bucket_name" {
  description = "The name (ID) of the S3 bucket."
  value       = aws_s3_bucket.this.id
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket."
  value       = aws_s3_bucket.this.arn
}
```

## Data Models

This module manages a single logical resource — the S3 bucket — with associated configuration resources. There is no application-level data model; the "data" is the Terraform state representation of the following AWS resources:

| Resource | Terraform Type | Key Attributes |
|----------|---------------|----------------|
| S3 Bucket | `aws_s3_bucket` | `bucket` (name), `arn`, `tags` |
| Public Access Block | `aws_s3_bucket_public_access_block` | 4 boolean flags |
| Encryption Config | `aws_s3_bucket_server_side_encryption_configuration` | `sse_algorithm = "AES256"` |
| Versioning | `aws_s3_bucket_versioning` | `status = "Enabled"` |
| Name Length Check | `terraform_data` | precondition on `local.bucket_name` length |

### Naming Convention

```
<tenant_name>-<environment>-bucket
```

- All lowercase (enforced via `lower()`)
- Max 63 characters total (S3 bucket name limit)
- `tenant_name`: 1–32 chars, `[a-z0-9-]`
- `environment`: 1–12 chars, `[a-z0-9-]`
- Suffix: `-bucket` (7 chars, including leading hyphen)

Worst-case length: 32 + 1 + 12 + 7 = 52 characters (within the 63-char limit by design).

## Correctness Properties

*Since this module is Infrastructure as Code (Terraform), traditional property-based testing with randomized inputs does not apply. Instead, the following correctness properties describe invariants that must hold for every valid invocation of the module. These properties are validated via `terraform plan` output inspection and `terraform test` assertions.*

### Property 1: Naming Correctness

*For any* valid `tenant_name` and `environment` inputs, the S3 bucket name SHALL always equal `lower(tenant_name)-lower(environment)-bucket`, and its length SHALL NOT exceed 63 characters.

**Validates: Requirements 1.1, 1.2, 1.5**

### Property 2: Security Invariant — Public Access Block

*For any* provisioned S3 bucket, the public access block SHALL always have all four flags set to `true`: `block_public_acls`, `ignore_public_acls`, `block_public_policy`, and `restrict_public_buckets`.

**Validates: Requirements 2.1**

### Property 3: Encryption Invariant

*For any* provisioned S3 bucket, the server-side encryption configuration SHALL always use the `AES256` algorithm (SSE-S3).

**Validates: Requirements 2.2**

### Property 4: Versioning Invariant

*For any* provisioned S3 bucket, the versioning status SHALL always be `"Enabled"`.

**Validates: Requirements 2.3**

### Property 5: Tag Completeness

*For any* provisioned S3 bucket, the resource SHALL always contain exactly three tags: `Tenant` (equal to `tenant_name`), `Environment` (equal to `environment`), and `ManagedBy` (equal to `"terraform"`).

**Validates: Requirements 6.1, 6.2, 6.3**

### Property 6: Validation Soundness

*For any* input where `tenant_name` or `environment` is empty, whitespace-only, contains invalid characters (after case normalization), exceeds length constraints, or produces a combined bucket name exceeding 63 characters, the module SHALL always reject the input at plan time with a descriptive validation error.

**Validates: Requirements 1.3, 1.4, 1.5, 3.1, 3.2, 3.4**

## Error Handling

### Validation Errors (Plan-Time)

All validation happens at `terraform plan` time via HCL `validation` blocks and `precondition` lifecycle rules:

| Condition | Error Message | Requirement |
|-----------|---------------|-------------|
| `tenant_name` empty/whitespace | "tenant_name must not be empty or whitespace-only." | 1.3, 3.4 |
| `tenant_name` invalid chars | "tenant_name must contain only lowercase letters, numbers, or hyphens after case normalization." | 1.4, 3.1, 3.4 |
| `tenant_name` length out of range | "tenant_name must be between 1 and 32 characters." | 3.1, 3.4 |
| `environment` empty/whitespace | "environment must not be empty or whitespace-only." | 1.3, 3.4 |
| `environment` invalid chars | "environment must contain only lowercase letters, numbers, or hyphens after case normalization." | 1.4, 3.2, 3.4 |
| `environment` length out of range | "environment must be between 1 and 12 characters." | 3.2, 3.4 |
| Combined name > 63 chars | "Combined bucket name '...' exceeds 63 characters." | 1.1, 1.5 |

### Apply-Time Errors

These are not explicitly handled in the module since they come from the AWS API:

- Bucket name already exists globally (AWS returns 409 BucketAlreadyExists)
- Insufficient IAM permissions (AWS returns 403 AccessDenied)

The module does not attempt to suppress or wrap these — they surface as standard Terraform errors.

## Testing Strategy

### Why Property-Based Testing Does Not Apply

This feature is Infrastructure as Code (Terraform). PBT is not appropriate because:
- Terraform modules are declarative configuration, not functions with inputs/outputs
- There are no algorithmic transformations to test across random inputs
- The "behavior" is expressed as a plan/state diff, not a return value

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

Terraform 1.6+ supports native `.tftest.hcl` files. Key test cases:

1. **Valid inputs produce correct bucket name** — Provide valid `tenant_name` and `environment`, assert `s3_bucket_name` output matches expected pattern.
2. **Uppercase inputs are lowercased** — Provide mixed-case inputs, assert bucket name is fully lowercase.
3. **Empty tenant_name fails validation** — Provide `""`, expect plan error.
4. **Whitespace-only environment fails** — Provide `"   "`, expect plan error.
5. **Invalid characters fail** — Provide `"my_tenant!"`, expect plan error.
6. **Oversized name fails** — Provide max-length values that exceed 63 chars combined, expect plan error.
7. **Tags are applied** — Assert the planned bucket has `Tenant`, `Environment`, and `ManagedBy` tags.
8. **Public access block is fully enabled** — Assert all four boolean flags are `true` in plan.
9. **Encryption uses AES256** — Assert `sse_algorithm` is `"AES256"` in plan.
10. **Versioning is enabled** — Assert versioning status is `"Enabled"` in plan.

### Integration Tests

Run in a disposable AWS account (or LocalStack):

1. `terraform apply` with valid inputs succeeds.
2. The created bucket has public access blocked (verified via AWS CLI / SDK).
3. The bucket has versioning enabled.
4. The bucket has SSE-S3 encryption.
5. `terraform destroy` cleans up all resources.

### CI Pipeline

```
terraform fmt -check -recursive
tflint --recursive
terraform test
```

Integration tests run on a separate schedule or on release tags only (to avoid AWS costs on every commit).

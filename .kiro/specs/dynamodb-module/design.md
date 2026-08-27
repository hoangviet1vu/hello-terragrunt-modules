# Design Document — DynamoDB Module

## Overview

This design describes the implementation of a conditionally-provisioned AWS DynamoDB table within the `modules/aws/` submodule. The DynamoDB resource is controlled by a feature flag (`enable_dynamodb`, default `false`) using `count`-based conditional creation. The naming convention follows `<tenant>-<env>-dtbl` (lowercased), and outputs use the `try(...[0].attr, null)` pattern to safely return null when the resource is disabled.

The table uses on-demand capacity (`PAY_PER_REQUEST`) for automatic scaling without manual provisioning. A single partition key (`PK`, type String) provides a minimal schema that consumers can extend via secondary indexes in their own configuration. Standard tags (`Tenant`, `Environment`, `ManagedBy`) are applied for cost allocation and ownership tracing.

## Architecture

```mermaid
graph TD
    Consumer["Module Consumer (Terragrunt / root module)"]
    Root["Root Module — main.tf"]
    AWS["modules/aws/"]
    DDB["dynamodb.tf"]
    S3["s3.tf"]
    ECR["ecr.tf"]
    Vars["variables.tf"]
    Outs["outputs.tf"]

    Consumer --> Root
    Root --> AWS
    AWS --> DDB
    AWS --> S3
    AWS --> ECR
    AWS --> Vars
    AWS --> Outs
```

### File Layout (DynamoDB-Relevant Files)

```
.
├── main.tf              # Root module: passes enable_dynamodb to submodule
├── variables.tf         # Root: enable_dynamodb variable
├── outputs.tf           # Root: dynamodb_table_name, dynamodb_table_arn passthroughs
├── version.tf           # Terraform >= 1.5, AWS provider ~> 5.0
└── modules/
    └── aws/
        ├── main.tf          # Comment-only entry point
        ├── s3.tf            # S3 bucket (unchanged)
        ├── ecr.tf           # ECR repository (unchanged)
        ├── dynamodb.tf      # DynamoDB table resource + locals
        ├── variables.tf     # enable_dynamodb variable + shared tenant/env variables
        └── outputs.tf       # dynamodb_table_name, dynamodb_table_arn outputs
```

### Design Decisions

| Decision | Rationale |
|----------|-----------|
| `count = var.enable_dynamodb ? 1 : 0` | Standard conditional creation pattern; consistent with ECR module |
| `lower()` on table name | Guarantees lowercase regardless of consumer input casing; consistent naming |
| `PAY_PER_REQUEST` billing mode | On-demand scaling with zero capacity planning; cost-effective for variable workloads |
| Single hash key `PK` (String) | Minimal schema — consumers define their own access patterns via attribute values |
| No sort key defined | Keeps the module simple; sort keys can be added via consumer configuration or module variables in the future |
| Outputs via `try(...[0].attr, null)` | Returns null cleanly when DynamoDB is disabled; avoids index errors on `count = 0` |
| No name length validation | DynamoDB table names allow 3–255 chars; worst case here is 32 + 1 + 12 + 5 = 50 chars — well within limit |
| Default `enable_dynamodb = false` | Opt-in resource; tenants not needing DynamoDB pay no cost |

## Components and Interfaces

### Root Module Changes

**Root `variables.tf`** — Contains:

```hcl
variable "enable_dynamodb" {
  type        = bool
  description = "Whether to create the DynamoDB table."
  default     = false
}
```

**Root `main.tf`** — Passes `enable_dynamodb` to submodule:

```hcl
module "aws" {
  source          = "./modules/aws"
  tenant_name     = var.tenant_name
  environment     = var.environment
  enable_dynamodb = var.enable_dynamodb
  enable_ecr      = var.enable_ecr
}
```

**Root `outputs.tf`** — Exposes DynamoDB outputs:

```hcl
output "dynamodb_table_name" {
  description = "The name of the DynamoDB table (null if disabled)."
  value       = module.aws.dynamodb_table_name
}

output "dynamodb_table_arn" {
  description = "The ARN of the DynamoDB table (null if disabled)."
  value       = module.aws.dynamodb_table_arn
}
```

### AWS Submodule — Variable (`modules/aws/variables.tf`)

The `enable_dynamodb` variable in the existing file:

```hcl
variable "enable_dynamodb" {
  type        = bool
  description = "Whether to create the DynamoDB table."
  default     = false
}
```

Shared `tenant_name` and `environment` variables (already defined with validation) are reused for DynamoDB naming without additional required variables.

### AWS Submodule — DynamoDB Resource (`modules/aws/dynamodb.tf`)

```hcl
locals {
  dynamodb_table_name = lower("${var.tenant_name}-${var.environment}-dtbl")
}

resource "aws_dynamodb_table" "this" {
  count = var.enable_dynamodb ? 1 : 0

  name         = local.dynamodb_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "PK"

  attribute {
    name = "PK"
    type = "S"
  }

  tags = {
    Tenant      = var.tenant_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
```

### AWS Submodule — Outputs (`modules/aws/outputs.tf`)

DynamoDB-specific outputs in the shared outputs file:

```hcl
output "dynamodb_table_name" {
  description = "The name of the DynamoDB table (null if disabled)."
  value       = try(aws_dynamodb_table.this[0].name, null)
}

output "dynamodb_table_arn" {
  description = "The ARN of the DynamoDB table (null if disabled)."
  value       = try(aws_dynamodb_table.this[0].arn, null)
}
```

## Data Models

This module manages a single logical resource — the DynamoDB table — with its inline attribute definitions. There is no application-level data model; the "data" is the Terraform state representation of the following AWS resource:

| Resource | Terraform Type | Key Attributes |
|----------|---------------|----------------|
| DynamoDB Table | `aws_dynamodb_table` | `name`, `arn`, `billing_mode`, `hash_key`, `tags` |

### Naming Convention

```
<tenant_name>-<environment>-dtbl
```

- All lowercase (enforced via `lower()`)
- `tenant_name`: 1–32 chars, `[a-z0-9-]`
- `environment`: 1–12 chars, `[a-z0-9-]`
- Suffix: `-dtbl` (5 chars, including leading hyphen)

Worst-case length: 32 + 1 + 12 + 5 = 50 characters (well within DynamoDB's 255-char limit).

### Resource Configuration Summary

| Setting | Value | Source Requirement |
|---------|-------|-------------------|
| `billing_mode` | `"PAY_PER_REQUEST"` | Req 1.1, 2.1 |
| `hash_key` | `"PK"` (type `"S"`) | Req 1.1, 2.2 |
| `count` | `var.enable_dynamodb ? 1 : 0` | Req 1.3, 1.4 |
| Tag: `Tenant` | `var.tenant_name` | Req 6.1 |
| Tag: `Environment` | `var.environment` | Req 6.2 |
| Tag: `ManagedBy` | `"terraform"` | Req 6.3 |

## Error Handling

### Validation Errors (Plan-Time)

Input validation is handled by the existing `tenant_name` and `environment` variable validation blocks in `modules/aws/variables.tf`. These apply to all resources including DynamoDB:

| Condition | Error Message | Requirement |
|-----------|---------------|-------------|
| `tenant_name` empty/whitespace | "tenant_name must not be empty or whitespace-only." | Req 1.6, 3.4 |
| `tenant_name` invalid chars | "tenant_name must contain only lowercase letters, numbers, or hyphens after case normalization." | Req 1.6, 3.4 |
| `tenant_name` length out of range | "tenant_name must be between 1 and 32 characters." | Req 1.6, 3.4 |
| `environment` empty/whitespace | "environment must not be empty or whitespace-only." | Req 1.6, 3.4 |
| `environment` invalid chars | "environment must contain only lowercase letters, numbers, or hyphens after case normalization." | Req 1.6, 3.4 |
| `environment` length out of range | "environment must be between 1 and 12 characters." | Req 1.6, 3.4 |

### Apply-Time Errors

These are not explicitly handled in the module since they come from the AWS API:

- Table name already exists in the account/region (AWS returns `ResourceInUseException`)
- Insufficient IAM permissions (AWS returns `AccessDeniedException`)
- Service quotas exceeded (AWS returns `LimitExceededException`)

The module does not attempt to suppress or wrap these — they surface as standard Terraform errors.

### Conditional Null Outputs

When `enable_dynamodb = false`:
- `dynamodb_table_name` → `null`
- `dynamodb_table_arn` → `null`

The `try()` function prevents index errors when `aws_dynamodb_table.this` has `count = 0`. Consumers should handle null values appropriately (e.g., with `coalesce()` or conditional logic in downstream modules).

## Correctness Properties

*Since this feature is Infrastructure as Code (Terraform), traditional property-based testing with randomized inputs does not apply. Instead, correctness properties are expressed as plan-verifiable assertions that the `terraform test` framework can check deterministically.*

### Property 1: Conditional Creation

WHEN `enable_dynamodb = true` THEN exactly 1 `aws_dynamodb_table` resource SHALL be planned for creation; WHEN `enable_dynamodb = false` THEN 0 `aws_dynamodb_table` resources SHALL appear in the plan.

**Validates: Requirements 1.3, 1.4**

### Property 2: Naming Invariant

For any valid combination of `tenant_name` and `environment`, the DynamoDB table name SHALL always equal `lower("<tenant_name>-<environment>-dtbl")`.

**Validates: Requirements 1.1, 1.2, 1.6**

### Property 3: Configuration Invariant

WHEN the DynamoDB table is created THEN `billing_mode` SHALL always be `"PAY_PER_REQUEST"` AND `hash_key` SHALL always be `"PK"` of type `"S"`.

**Validates: Requirements 2.1, 2.2**

### Property 4: Tagging Invariant

WHEN the DynamoDB table exists THEN it SHALL have exactly three required tags: `Tenant` (matching `var.tenant_name`), `Environment` (matching `var.environment`), and `ManagedBy` (equal to `"terraform"`).

**Validates: Requirements 6.1, 6.2, 6.3**

### Property 5: Output Invariant

WHEN `enable_dynamodb = true` THEN `dynamodb_table_name` and `dynamodb_table_arn` outputs SHALL be non-null; WHEN `enable_dynamodb = false` THEN both outputs SHALL be `null`.

**Validates: Requirements 4.1, 4.2**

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

Terraform 1.6+ supports native `.tftest.hcl` files. Key test cases for the DynamoDB module:

**Conditional creation (Requirement 1):**
1. `enable_dynamodb = true` — Assert DynamoDB table is planned for creation.
2. `enable_dynamodb = false` — Assert no DynamoDB resources in plan.
3. `enable_dynamodb` not provided — Assert defaults to false, no DynamoDB resources.

**Naming (Requirements 1, 2):**
4. Valid inputs produce correct table name — Provide `tenant_name = "acme"`, `environment = "prod"`, assert name is `acme-prod-dtbl`.
5. Mixed-case inputs are lowercased — Provide `tenant_name = "AcMe"`, `environment = "Prod"`, assert name is `acme-prod-dtbl`.
6. Name uses correct suffix — Assert table name ends with `-dtbl`.

**Configuration (Requirement 2):**
7. Billing mode is PAY_PER_REQUEST — Assert `billing_mode` attribute in plan.
8. Hash key is `PK` of type `S` — Assert `hash_key` and attribute definition in plan.

**Tagging (Requirement 6):**
9. Tags are applied when enabled — Assert planned DynamoDB table has `Tenant`, `Environment`, and `ManagedBy` tags.
10. Tag values match inputs — Assert `Tenant = var.tenant_name`, `Environment = var.environment`, `ManagedBy = "terraform"`.

**Outputs (Requirement 4):**
11. `dynamodb_table_name` is non-null when enabled — Assert output is set after apply.
12. `dynamodb_table_arn` is non-null when enabled — Assert output is set after apply.
13. Both outputs are null when disabled — Assert null outputs with `enable_dynamodb = false`.
14. Null outputs do not raise errors during plan — Assert clean plan when disabled.

**Input validation (Requirements 3, 1.6):**
15. Empty `tenant_name` fails validation — Provide `""`, expect plan error.
16. Whitespace-only `environment` fails — Provide `"   "`, expect plan error.
17. Invalid characters fail — Provide `"my_tenant!"`, expect plan error.
18. Oversized `tenant_name` fails — Provide 33-char string, expect plan error.

### Integration Tests

Run in a disposable AWS account (or LocalStack):

1. `terraform apply` with `enable_dynamodb = true` succeeds.
2. The created table has `BillingMode = PAY_PER_REQUEST` (verified via AWS CLI: `aws dynamodb describe-table`).
3. The table has a partition key `PK` of type `S`.
4. The table has correct tags (`Tenant`, `Environment`, `ManagedBy`).
5. The table name matches the expected `<tenant>-<env>-dtbl` pattern.
6. `terraform apply` with `enable_dynamodb = false` produces no DynamoDB resources.
7. `terraform destroy` cleans up all resources.

### CI Pipeline

```
terraform fmt -check -recursive
tflint --recursive
terraform test
```

Integration tests run on a separate schedule or on release tags only (to avoid AWS costs on every commit).

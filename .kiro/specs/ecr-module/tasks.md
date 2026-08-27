# Implementation Plan: ECR Module

## Overview

Add a conditionally-provisioned AWS ECR repository to the existing `modules/aws/` submodule. The implementation follows the established DynamoDB pattern: a `enable_ecr` boolean feature flag (default `false`) controls resource creation via `count`, naming follows `<tenant>-<env>-ecr` (lowercased), and outputs use `try(...[0].attr, null)` for safe null handling when disabled. The ECR repository enforces image scanning on push, tag immutability, and AES256 encryption at rest.

## Tasks

- [x] 1. Add ECR feature flag variable to AWS submodule
  - [x] 1.1 Add `enable_ecr` variable to `modules/aws/variables.tf`
    - Add `variable "enable_ecr"` block with type `bool`, default `false`, and description
    - Follow the same pattern as existing `enable_dynamodb` variable
    - _Requirements: 1.1, 1.2, 1.3_

- [x] 2. Implement ECR repository resource
  - [x] 2.1 Create `modules/aws/ecr.tf` with ECR repository resource and name validation
    - Define `local.ecr_repository_name` using `lower("${var.tenant_name}-${var.environment}-ecr")`
    - Add `terraform_data.ecr_name_length_check` with precondition validating combined name <= 256 chars (conditional on `enable_ecr`)
    - Create `aws_ecr_repository.this` with `count = var.enable_ecr ? 1 : 0`
    - Set `name = local.ecr_repository_name`
    - Set `image_tag_mutability = "IMMUTABLE"`
    - Add `image_scanning_configuration` block with `scan_on_push = true`
    - Add `encryption_configuration` block with `encryption_type = "AES256"`
    - Apply standard tags: `Tenant`, `Environment`, `ManagedBy`
    - _Requirements: 1.1, 1.2, 2.1, 2.2, 2.3, 2.4, 3.1, 3.2, 3.3, 4.1, 5.1, 7.1_

- [x] 3. Add ECR outputs to AWS submodule
  - [x] 3.1 Add `ecr_repository_url` and `ecr_repository_arn` outputs to `modules/aws/outputs.tf`
    - Output `ecr_repository_url` using `try(aws_ecr_repository.this[0].repository_url, null)`
    - Output `ecr_repository_arn` using `try(aws_ecr_repository.this[0].arn, null)`
    - _Requirements: 6.1, 6.2, 6.3, 6.4_

- [x] 4. Update root module to pass through ECR feature flag and outputs
  - [x] 4.1 Add `enable_ecr` variable to root `variables.tf`
    - Add `variable "enable_ecr"` block with type `bool`, default `false`, and description
    - _Requirements: 1.3_

  - [x] 4.2 Update root `main.tf` to pass `enable_ecr` to the AWS module
    - Add `enable_ecr = var.enable_ecr` to the existing `module "aws"` block
    - _Requirements: 1.1, 1.2_

  - [x] 4.3 Add ECR outputs to root `outputs.tf`
    - Output `ecr_repository_url` from `module.aws.ecr_repository_url`
    - Output `ecr_repository_arn` from `module.aws.ecr_repository_arn`
    - _Requirements: 6.1, 6.2, 6.3, 6.4_

- [x] 5. Checkpoint - Format and lint
  - Run `terraform fmt -recursive` to ensure consistent formatting
  - Run `tflint --recursive` to validate best practices
  - Ensure all checks pass, ask the user if questions arise.

- [x] 6. Write Terraform tests for ECR module
  - [x] 6.1 Create `tests/ecr_conditional_creation.tftest.hcl` for conditional creation tests
    - Test `enable_ecr = true` creates ECR repository in plan
    - Test `enable_ecr = false` produces no ECR resources in plan
    - Test `enable_ecr` defaults to false when not provided (no ECR resources)
    - _Requirements: 1.1, 1.2, 1.3_

  - [x] 6.2 Create `tests/ecr_naming.tftest.hcl` for naming convention tests
    - Test valid inputs produce correct repo name (`acme-prod-ecr`)
    - Test mixed-case inputs are lowercased (`AcMe` + `Prod` -> `acme-prod-ecr`)
    - Test name contains only valid characters `[a-z0-9-]`
    - _Requirements: 2.1, 2.2, 2.4_

  - [x] 6.3 Create `tests/ecr_security.tftest.hcl` for security configuration tests
    - Test `image_tag_mutability` is set to `IMMUTABLE`
    - Test `scan_on_push` is set to `true`
    - Test `encryption_type` is set to `AES256`
    - Test tags are correctly applied (`Tenant`, `Environment`, `ManagedBy`)
    - _Requirements: 3.1, 3.2, 3.3, 4.1, 5.1, 7.1_

  - [x] 6.4 Create `tests/ecr_outputs.tftest.hcl` for output tests
    - Test `ecr_repository_url` is non-null when `enable_ecr = true`
    - Test `ecr_repository_arn` is non-null when `enable_ecr = true`
    - Test both outputs are null when `enable_ecr = false`
    - _Requirements: 6.1, 6.2, 6.3, 6.4_

- [x] 7. Final checkpoint - Ensure all checks pass
  - Run `terraform fmt -recursive`
  - Run `tflint --recursive`
  - Run `terraform test` to validate all test cases
  - Ensure all checks pass, ask the user if questions arise.

## Notes

- No tasks are marked optional since the design has no Correctness Properties section (IaC does not use property-based testing)
- Each task references specific requirements for traceability
- The ECR module follows the same conditional creation pattern as DynamoDB (`count` with feature flag)
- After every code change, `terraform fmt -recursive` and `tflint --recursive` must pass
- Terraform tests use the native `.tftest.hcl` framework (Terraform 1.6+)
- Test files follow the same pattern as existing S3 tests in `tests/`

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "4.1"] },
    { "id": 1, "tasks": ["2.1", "4.2"] },
    { "id": 2, "tasks": ["3.1", "4.3"] },
    { "id": 3, "tasks": ["6.1", "6.2", "6.3", "6.4"] }
  ]
}
```

# Implementation Plan: S3 Bucket Module

## Overview

Implement a reusable Terraform module that provisions an S3 bucket for each tenant-environment pair under `modules/aws/`. The root module composes the submodule, passes through variables, and re-exposes outputs. The implementation follows the project's one-file-per-resource convention and includes input validation, security best practices (public access blocking, encryption, versioning), and tagging.

## Tasks

- [x] 1. Set up project structure and version constraints
  - [x] 1.1 Create `version.tf` with Terraform and AWS provider version constraints
    - Define `required_version = ">= 1.5"` and AWS provider `~> 5.0`
    - _Requirements: 5.5_

  - [x] 1.2 Create `modules/aws/` directory structure with placeholder `main.tf`
    - Create directory `modules/aws/`
    - Add an empty or minimal `main.tf` as the submodule entry point
    - _Requirements: 5.1_

- [x] 2. Implement AWS submodule variables with validation
  - [x] 2.1 Create `modules/aws/variables.tf` with `tenant_name` and `environment` variables
    - Define `tenant_name` as required string, 1-32 chars, `[a-z0-9-]` after normalization
    - Add validation blocks: non-empty, valid characters, length constraints
    - Define `environment` as required string, 1-12 chars, `[a-z0-9-]` after normalization
    - Add validation blocks: non-empty, valid characters, length constraints
    - _Requirements: 1.3, 1.4, 3.1, 3.2, 3.3, 3.4_

- [x] 3. Implement S3 bucket resources
  - [x] 3.1 Create `modules/aws/s3.tf` with bucket resource and name length validation
    - Define `local.bucket_name` using `lower("${var.tenant_name}-${var.environment}-bucket")`
    - Add `terraform_data` resource with precondition to validate combined name <= 63 chars
    - Create `aws_s3_bucket.this` with `bucket = local.bucket_name` and tags (Tenant, Environment, ManagedBy)
    - _Requirements: 1.1, 1.2, 1.5, 6.1, 6.2, 6.3_

  - [x] 3.2 Add public access block, encryption, and versioning resources to `modules/aws/s3.tf`
    - Create `aws_s3_bucket_public_access_block.this` with all four flags set to `true`
    - Create `aws_s3_bucket_server_side_encryption_configuration.this` with `sse_algorithm = "AES256"`
    - Create `aws_s3_bucket_versioning.this` with `status = "Enabled"`
    - _Requirements: 2.1, 2.2, 2.3_

- [x] 4. Implement AWS submodule outputs
  - [x] 4.1 Create `modules/aws/outputs.tf` with `s3_bucket_name` and `s3_bucket_arn`
    - Output `s3_bucket_name` from `aws_s3_bucket.this.id`
    - Output `s3_bucket_arn` from `aws_s3_bucket.this.arn`
    - _Requirements: 4.1, 4.2_

- [x] 5. Implement root module passthrough
  - [x] 5.1 Create root `variables.tf` with `tenant_name` and `environment` declarations
    - Define both variables as type string with descriptions
    - _Requirements: 5.4_

  - [x] 5.2 Create root `main.tf` composing the AWS submodule
    - Add `module "aws"` block with `source = "./modules/aws"`
    - Pass `tenant_name` and `environment` variables through
    - _Requirements: 5.4_

  - [x] 5.3 Create root `outputs.tf` exposing submodule outputs
    - Output `s3_bucket_name` from `module.aws.s3_bucket_name`
    - Output `s3_bucket_arn` from `module.aws.s3_bucket_arn`
    - _Requirements: 4.1, 4.2, 5.4_

- [x] 6. Checkpoint - Format and lint
  - Run `terraform fmt -recursive` to ensure consistent formatting
  - Run `tflint --recursive` to validate best practices
  - Ensure all checks pass, ask the user if questions arise.

- [x] 7. Write Terraform tests
  - [x] 7.1 Create `tests/` directory and write `.tftest.hcl` test cases for valid inputs
    - Test valid inputs produce correct lowercase bucket name
    - Test mixed-case inputs are normalized to lowercase
    - Test tags are correctly applied (Tenant, Environment, ManagedBy)
    - _Requirements: 1.1, 1.2, 6.1, 6.2, 6.3_

  - [x] 7.2 Write `.tftest.hcl` test cases for validation errors
    - Test empty `tenant_name` fails with validation error
    - Test whitespace-only `environment` fails with validation error
    - Test invalid characters fail with validation error
    - Test oversized combined name (> 63 chars) fails with validation error
    - _Requirements: 1.3, 1.4, 1.5, 3.4_

  - [x] 7.3 Write `.tftest.hcl` test cases for security configuration
    - Test public access block has all four flags set to `true`
    - Test encryption uses AES256
    - Test versioning is enabled
    - _Requirements: 2.1, 2.2, 2.3_

- [x] 8. Final checkpoint - Ensure all checks pass
  - Run `terraform fmt -recursive`
  - Run `tflint --recursive`
  - Run `terraform test` (if test files were created)
  - Ensure all checks pass, ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Each task references specific requirements for traceability
- The S3 bucket has no feature flag (`enable_s3`) since it is always created per requirements
- Checkpoints ensure formatting and linting pass before proceeding
- Terraform tests use the native `.tftest.hcl` framework (Terraform 1.6+)
- After every code change, `terraform fmt -recursive` and `tflint --recursive` must pass

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "1.2"] },
    { "id": 1, "tasks": ["2.1"] },
    { "id": 2, "tasks": ["3.1", "4.1", "5.1"] },
    { "id": 3, "tasks": ["3.2", "5.2"] },
    { "id": 4, "tasks": ["5.3"] },
    { "id": 5, "tasks": ["7.1", "7.2", "7.3"] }
  ]
}
```

# Implementation Plan: DynamoDB Module

## Overview

The DynamoDB table resource is already implemented in `modules/aws/dynamodb.tf` with the correct conditional creation pattern, naming convention, configuration, tagging, and outputs. The tasks focus on verifying the existing implementation matches the spec and adding comprehensive Terraform test cases following the project's established `.tftest.hcl` pattern (same structure as the ECR tests in `tests/`).

## Tasks

- [x] 1. Verify existing implementation against requirements and design
  - [x] 1.1 Audit `modules/aws/dynamodb.tf` against design spec
    - Confirm `count = var.enable_dynamodb ? 1 : 0` conditional creation
    - Confirm `local.dynamodb_table_name = lower("${var.tenant_name}-${var.environment}-dtbl")`
    - Confirm `billing_mode = "PAY_PER_REQUEST"` and `hash_key = "PK"` with type `"S"`
    - Confirm tags: `Tenant`, `Environment`, `ManagedBy = "terraform"`
    - _Requirements: 1.1, 1.2, 1.3, 2.1, 2.2, 2.3, 5.1, 5.4, 6.1, 6.2, 6.3_

  - [x] 1.2 Audit `modules/aws/variables.tf` for `enable_dynamodb` variable
    - Confirm type `bool`, default `false`, description present
    - Confirm `tenant_name` and `environment` validations are in place
    - _Requirements: 1.4, 3.1, 3.2, 3.3, 3.4, 3.5, 5.2_

  - [x] 1.3 Audit `modules/aws/outputs.tf` for DynamoDB outputs
    - Confirm `dynamodb_table_name` uses `try(aws_dynamodb_table.this[0].name, null)`
    - Confirm `dynamodb_table_arn` uses `try(aws_dynamodb_table.this[0].arn, null)`
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 5.3_

  - [x] 1.4 Audit root module passthrough
    - Confirm `variables.tf` has `enable_dynamodb` with type `bool`, default `false`
    - Confirm `main.tf` passes `enable_dynamodb = var.enable_dynamodb` to AWS module
    - Confirm `outputs.tf` exposes `dynamodb_table_name` and `dynamodb_table_arn` from `module.aws`
    - _Requirements: 1.1, 4.1, 4.2_

- [x] 2. Checkpoint - Verify formatting and linting
  - Run `terraform fmt -recursive` to ensure consistent formatting
  - Run `tflint --recursive` to validate best practices
  - Ensure all checks pass, ask the user if questions arise.

- [x] 3. Write Terraform tests for DynamoDB conditional creation
  - [x] 3.1 Create `tests/dynamodb_conditional_creation.tftest.hcl`
    - Test `enable_dynamodb = true` creates exactly 1 DynamoDB table in plan
    - Test `enable_dynamodb = false` produces 0 DynamoDB resources in plan
    - Test `enable_dynamodb` defaults to false when not provided (no DynamoDB resources)
    - _Requirements: 1.1, 1.3, 1.4_

- [x] 4. Write Terraform tests for DynamoDB naming convention
  - [x] 4.1 Create `tests/dynamodb_naming.tftest.hcl`
    - Test valid inputs produce correct table name (`acme-prod-dtbl`)
    - Test mixed-case inputs are lowercased (`AcMe` + `Prod` -> `acme-prod-dtbl`)
    - Test name uses correct `-dtbl` suffix
    - Test name contains only valid characters `[a-z0-9-]`
    - _Requirements: 1.1, 1.2, 1.6, 2.3_

- [x] 5. Write Terraform tests for DynamoDB configuration and tagging
  - [x] 5.1 Create `tests/dynamodb_configuration.tftest.hcl`
    - Test `billing_mode` is set to `PAY_PER_REQUEST`
    - Test `hash_key` is `PK` with attribute type `S`
    - Test tags `Tenant`, `Environment`, `ManagedBy` are correctly applied
    - Test tag values match input variables
    - _Requirements: 2.1, 2.2, 6.1, 6.2, 6.3, 6.4_

- [x] 6. Write Terraform tests for DynamoDB outputs
  - [x] 6.1 Create `tests/dynamodb_outputs.tftest.hcl`
    - Test `dynamodb_table_name` resource exists when enabled (ensuring non-null after apply)
    - Test `dynamodb_table_arn` resource exists when enabled (ensuring non-null after apply)
    - Test both outputs are `null` when `enable_dynamodb = false`
    - Test outputs resolve without error when disabled
    - _Requirements: 4.1, 4.2, 4.3, 4.4_

- [x] 7. Write Terraform tests for input validation
  - [x] 7.1 Create `tests/dynamodb_validation.tftest.hcl`
    - Test empty `tenant_name` fails validation
    - Test whitespace-only `environment` fails validation
    - Test invalid characters in `tenant_name` fail validation
    - Test oversized `tenant_name` (33 chars) fails validation
    - Test oversized `environment` (13 chars) fails validation
    - _Requirements: 1.6, 3.4_

- [x] 8. Final checkpoint - Ensure all checks pass
  - Run `terraform fmt -recursive`
  - Run `tflint --recursive`
  - Run `terraform test` to validate all test cases
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- No tasks are marked optional since the design explicitly states property-based testing does not apply for IaC
- The DynamoDB implementation already exists in full — tasks focus on verification and test coverage
- Each task references specific requirements for traceability
- Test files follow the same `.tftest.hcl` pattern as existing ECR tests in `tests/`
- After writing tests, `terraform fmt -recursive` and `tflint --recursive` must pass
- Terraform tests use the native `.tftest.hcl` framework (Terraform 1.6+)
- Tests run at the `modules/aws` level using `module { source = "./modules/aws" }`

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "1.2", "1.3", "1.4"] },
    { "id": 1, "tasks": ["3.1", "4.1", "5.1", "6.1", "7.1"] }
  ]
}
```

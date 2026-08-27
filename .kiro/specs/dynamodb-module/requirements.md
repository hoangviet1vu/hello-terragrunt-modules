# Requirements Document

## Introduction

Add a DynamoDB table resource to the `tenant-base` Terraform module. The table is optionally created per tenant-environment pair, controlled by the `enable_dynamodb` feature flag (default: false). The module follows the project naming convention (`<tenant>-<env>-dtbl`, lowercased) and lives under `modules/aws/`.

## Glossary

- **Tenant_Base_Module**: The reusable Terraform module under `modules/aws/` that provisions per-tenant cloud resources.
- **DynamoDB_Table**: An AWS DynamoDB table provisioned conditionally by the Tenant_Base_Module.
- **Tenant_Name**: A string identifier for the tenant, used as a prefix in resource naming.
- **Environment**: A string identifier for the deployment environment (e.g., dev, test, prod), used in resource naming.
- **Feature_Flag**: A boolean variable (`enable_dynamodb`) that controls whether the DynamoDB_Table is created.
- **Root_Module**: The top-level `main.tf` that composes and exposes submodules.

## Requirements

### Requirement 1: Conditional DynamoDB Table Creation

**User Story:** As a platform engineer, I want a DynamoDB table optionally created for a tenant-environment pair, so that tenants who need a NoSQL store can opt in without affecting others.

#### Acceptance Criteria

1. WHERE `enable_dynamodb` is true AND `tenant_name` and `environment` pass variable validation, THE Tenant_Base_Module SHALL create a DynamoDB table named `<tenant_name>-<environment>-dtbl` in lowercase with billing mode PAY_PER_REQUEST and a partition key named `PK` of type String.
2. THE Tenant_Base_Module SHALL enforce lowercase on the table name regardless of input casing.
3. WHERE `enable_dynamodb` is false, THE Tenant_Base_Module SHALL NOT create a DynamoDB table and SHALL output null for the DynamoDB table name and ARN.
4. THE Tenant_Base_Module SHALL default `enable_dynamodb` to false when the variable is not explicitly provided.
5. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL output the DynamoDB table name and ARN.
6. IF `tenant_name` or `environment` fails validation constraints (tenant_name: 1–32 characters, lowercase alphanumeric and hyphens; environment: 1–12 characters, lowercase alphanumeric and hyphens), THEN THE Tenant_Base_Module SHALL reject the input with a validation error at plan time.

### Requirement 2: DynamoDB Table Configuration

**User Story:** As a platform engineer, I want the DynamoDB table to use on-demand capacity, so that it scales automatically without manual provisioning of read/write capacity.

#### Acceptance Criteria

1. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL create the DynamoDB table with `PAY_PER_REQUEST` billing mode.
2. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL define a hash key named `PK` of type String (`S`) on the DynamoDB table.
3. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL name the DynamoDB table using the lowercased pattern `<tenant_name>-<environment>-dtbl`.
4. WHERE `enable_dynamodb` is false, THE Tenant_Base_Module SHALL not create the DynamoDB table and SHALL output `null` for the table name and ARN.

### Requirement 3: Module Interface — Variables

**User Story:** As a module consumer, I want a clear variable interface for controlling DynamoDB provisioning, so that I can enable or disable the table with a single flag.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL expose an `enable_dynamodb` variable of type bool with a default value of false and a description stating its purpose.
2. THE Tenant_Base_Module SHALL reuse the existing `tenant_name` variable (string, 1-32 chars, regex `^[a-z0-9-]+$`, not empty or whitespace-only) for DynamoDB table naming without introducing additional required variables.
3. THE Tenant_Base_Module SHALL reuse the existing `environment` variable (string, 1-12 chars, regex `^[a-z0-9-]+$`, not empty or whitespace-only) for DynamoDB table naming without introducing additional required variables.
4. IF `tenant_name` or `environment` is provided with characters outside the regex `^[a-z0-9-]+$`, length outside the allowed range, or a value that is empty or whitespace-only, THEN THE Tenant_Base_Module SHALL fail at plan time with a validation error message identifying the offending variable and the violated constraint.
5. THE Tenant_Base_Module SHALL NOT require any additional input variables beyond `enable_dynamodb`, `tenant_name`, and `environment` in order to provision or skip the DynamoDB table.

### Requirement 4: Module Interface — Outputs

**User Story:** As a module consumer, I want the DynamoDB table name and ARN exposed as outputs, so that downstream modules and configurations can reference them when the table exists.

#### Acceptance Criteria

1. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL output the DynamoDB table name as `dynamodb_table_name` with a string value matching the pattern `<tenant_name>-<environment>-dtbl`.
2. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL output the DynamoDB table ARN as `dynamodb_table_arn` with a string value containing a valid AWS ARN referencing the created table.
3. WHERE `enable_dynamodb` is false, THE Tenant_Base_Module SHALL output `null` for `dynamodb_table_name` and `null` for `dynamodb_table_arn`.
4. IF the DynamoDB resource does not exist due to `enable_dynamodb` being false, THEN THE Tenant_Base_Module SHALL resolve the output values to `null` without raising an error during `terraform plan` or `terraform apply`.

### Requirement 5: Project Structure

**User Story:** As a developer, I want the DynamoDB resource defined in its own file within the standard module layout, so that the codebase remains organized.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL define the `aws_dynamodb_table` resource and any DynamoDB-specific locals in `modules/aws/dynamodb.tf` and in no other file.
2. THE Tenant_Base_Module SHALL define the `enable_dynamodb` variable with type `bool` and default value `false` in `modules/aws/variables.tf`.
3. THE Tenant_Base_Module SHALL define `dynamodb_table_name` and `dynamodb_table_arn` outputs in `modules/aws/outputs.tf`, each returning `null` when DynamoDB is disabled.
4. THE `modules/aws/dynamodb.tf` file SHALL contain only DynamoDB-related resource and local definitions and SHALL NOT define variables, outputs, or resources for other services.

### Requirement 6: Tagging

**User Story:** As a platform engineer, I want consistent tags on the DynamoDB table, so that resources are identifiable and cost-attributable.

#### Acceptance Criteria

1. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL apply a `Tenant` tag with the value of the `tenant_name` variable (as provided after input validation) to the DynamoDB table.
2. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL apply an `Environment` tag with the value of the `environment` variable (as provided after input validation) to the DynamoDB table.
3. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL apply a `ManagedBy` tag with the literal value `terraform` to the DynamoDB table.
4. WHERE `enable_dynamodb` is true, THE Tenant_Base_Module SHALL apply at minimum the three tags (`Tenant`, `Environment`, `ManagedBy`) to the DynamoDB table; additional tags do not constitute a failure.

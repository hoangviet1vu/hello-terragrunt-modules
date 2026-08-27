# Requirements Document

## Introduction

Add an S3 bucket resource to the `tenant-base` Terraform module. The bucket is always created for every tenant and environment combination, following the project's naming convention (`<tenant>-<env>-bucket`, lowercased). The module lives under `modules/aws/` and exposes the bucket name and ARN as outputs.

## Glossary

- **Tenant_Base_Module**: The reusable Terraform module under `modules/aws/` that provisions per-tenant cloud resources.
- **S3_Bucket**: An AWS Simple Storage Service bucket provisioned by the Tenant_Base_Module.
- **Tenant_Name**: A string identifier for the tenant, used as a prefix in resource naming.
- **Environment**: A string identifier for the deployment environment (e.g., dev, test, prod), used in resource naming.
- **Root_Module**: The top-level `main.tf` that composes and exposes submodules.

## Requirements

### Requirement 1: S3 Bucket Creation

**User Story:** As a platform engineer, I want an S3 bucket created for every tenant-environment pair, so that each tenant has dedicated object storage in each environment.

#### Acceptance Criteria

1. WHEN `tenant_name` and `environment` are provided, THE Tenant_Base_Module SHALL create an S3 bucket named `<tenant_name>-<environment>-bucket` in lowercase, where the total bucket name length does not exceed 63 characters.
2. THE Tenant_Base_Module SHALL enforce lowercase on the bucket name regardless of input casing.
3. IF the `tenant_name` or `environment` variable is empty or contains only whitespace, THEN THE Tenant_Base_Module SHALL fail with a validation error indicating which variable is invalid.
4. IF the `tenant_name` or `environment` variable contains characters other than lowercase letters, numbers, or hyphens (after case normalization), THEN THE Tenant_Base_Module SHALL fail with a validation error indicating the invalid characters.
5. IF the combined bucket name (`<tenant_name>-<environment>-bucket`) exceeds 63 characters, THEN THE Tenant_Base_Module SHALL fail with a validation error indicating the name exceeds the maximum allowed length.

### Requirement 2: S3 Bucket Configuration

**User Story:** As a platform engineer, I want the S3 bucket to follow AWS security best practices, so that stored objects are protected by default.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL attach a public access block to the S3 bucket with all four settings enabled: `block_public_acls`, `ignore_public_acls`, `block_public_policy`, and `restrict_public_buckets`.
2. THE Tenant_Base_Module SHALL enable server-side encryption on the S3 bucket using the SSE-S3 encryption type with the AES256 algorithm.
3. THE Tenant_Base_Module SHALL set the versioning status of the S3 bucket to Enabled.

### Requirement 3: Module Interface — Variables

**User Story:** As a module consumer, I want a clear and minimal variable interface, so that I can provision the bucket with just a tenant name and environment.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL expose a required `tenant_name` variable of type string that accepts only lowercase alphanumeric characters and hyphens, with a length between 1 and 32 characters.
2. THE Tenant_Base_Module SHALL expose a required `environment` variable of type string that accepts only lowercase alphanumeric characters and hyphens, with a length between 1 and 12 characters.
3. THE Tenant_Base_Module SHALL NOT require any additional variables to create the S3 bucket (no feature flag needed).
4. IF `tenant_name` or `environment` is provided with characters or length outside the allowed constraints, THEN THE Tenant_Base_Module SHALL fail with a validation error indicating which variable is invalid and what constraints apply.

### Requirement 4: Module Interface — Outputs

**User Story:** As a module consumer, I want the bucket name and ARN exposed as outputs, so that downstream modules and configurations can reference them.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL output the S3 bucket name as `s3_bucket_name` containing the bucket identifier.
2. THE Tenant_Base_Module SHALL output the S3 bucket ARN as `s3_bucket_arn` containing the full Amazon Resource Name.

### Requirement 5: Project Structure

**User Story:** As a developer, I want the S3 resource defined in its own file within the standard module layout, so that the codebase remains organized and easy to navigate.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL define all S3-related resources (bucket, public access block, encryption, versioning) in `modules/aws/s3.tf`.
2. THE Tenant_Base_Module SHALL define input variables in `modules/aws/variables.tf`.
3. THE Tenant_Base_Module SHALL define outputs in `modules/aws/outputs.tf`.
4. THE Root_Module SHALL reference the Tenant_Base_Module in `main.tf` using a `module` block with `source = "./modules/aws"`, pass `tenant_name` and `environment` as input variables, and expose the submodule outputs.
5. THE Root_Module SHALL define provider and Terraform version constraints in `version.tf`, specifying a required minimum Terraform version and the AWS provider with a version constraint.

### Requirement 6: Tagging

**User Story:** As a platform engineer, I want consistent tags on the S3 bucket, so that resources are identifiable and cost-attributable.

#### Acceptance Criteria

1. THE Tenant_Base_Module SHALL apply a `Tenant` tag with the value of `tenant_name` to the S3 bucket.
2. THE Tenant_Base_Module SHALL apply an `Environment` tag with the value of `environment` to the S3 bucket.
3. THE Tenant_Base_Module SHALL apply a `ManagedBy` tag with the value `terraform` to the S3 bucket.

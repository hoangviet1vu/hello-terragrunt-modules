# Requirements Document

## Introduction

Add an ECR (Elastic Container Registry) repository resource to the AWS Terraform module. The ECR repository follows the same tenant-based isolation and feature-flag patterns established by existing resources (S3, DynamoDB). It is conditionally created via an `enable_ecr` boolean variable, uses the standard naming convention, and applies security best practices including image scanning and tag immutability.

## Glossary

- **ECR_Module**: The Terraform resource definition for an AWS ECR repository within the `modules/aws/` directory.
- **Feature_Flag**: A boolean input variable (`enable_ecr`) that controls whether the ECR repository resource is provisioned.
- **Naming_Convention**: The pattern `<tenant>-<env>-ecr`, lowercased, used to identify the ECR repository.
- **Image_Scanning**: AWS ECR feature that automatically scans container images for known vulnerabilities on push.
- **Tag_Immutability**: AWS ECR setting that prevents image tags from being overwritten once pushed.

## Requirements

### Requirement 1: Conditional ECR Repository Creation

**User Story:** As a platform engineer, I want to optionally provision an ECR repository per tenant and environment, so that container image storage is only created when needed.

#### Acceptance Criteria

1. WHERE `enable_ecr` is set to true, THE ECR_Module SHALL create one AWS ECR repository.
2. WHERE `enable_ecr` is set to false, THE ECR_Module SHALL not create any ECR repository resources.
3. THE Feature_Flag SHALL default to false when not explicitly provided.

### Requirement 2: Repository Naming

**User Story:** As a platform engineer, I want the ECR repository name to follow the established naming convention, so that resources are consistently identifiable across tenants and environments.

#### Acceptance Criteria

1. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL name it using the pattern `<tenant_name>-<environment>-ecr`.
2. WHEN an ECR repository is created, THE ECR_Module SHALL convert the entire repository name to lowercase before applying it to the resource.
3. IF the combined repository name exceeds 256 characters, THEN THE ECR_Module SHALL reject the input with an error message indicating the maximum allowed length and the actual length of the supplied name.
4. WHEN an ECR repository is created, THE ECR_Module SHALL compose the name using only the characters `a-z`, `0-9`, and `-` (hyphen) as enforced by the `tenant_name` and `environment` variable validations.

### Requirement 3: Resource Tagging

**User Story:** As a platform engineer, I want standard tags applied to the ECR repository, so that cost allocation and resource ownership are traceable.

#### Acceptance Criteria

1. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL apply a `Tenant` tag with the value of the `tenant_name` variable.
2. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL apply an `Environment` tag with the value of the `environment` variable.
3. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL apply a `ManagedBy` tag with the literal value `terraform`.
4. WHEN a Terraform apply is executed and the ECR repository already exists, THE ECR_Module SHALL preserve all three standard tags (`Tenant`, `Environment`, `ManagedBy`) with their current expected values.
5. IF `enable_ecr` is false, THEN THE ECR_Module SHALL not create the ECR repository and SHALL not produce any tag-related resources.

### Requirement 4: Image Scanning on Push

**User Story:** As a security engineer, I want container images scanned automatically when pushed, so that vulnerabilities are detected early.

#### Acceptance Criteria

1. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL enable basic image scanning on push by setting `scan_on_push` to true in the repository's scanning configuration.
2. IF `enable_ecr` is false, THEN THE ECR_Module SHALL not create an ECR repository and SHALL return null for all ECR-related outputs.

### Requirement 5: Tag Immutability

**User Story:** As a release engineer, I want image tags to be immutable, so that deployed image references cannot be silently replaced.

#### Acceptance Criteria

1. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL set the image tag mutability to IMMUTABLE.

### Requirement 6: Module Outputs

**User Story:** As a module consumer, I want the ECR repository URL and ARN exposed as outputs, so that downstream modules and services can reference the registry.

#### Acceptance Criteria

1. WHERE `enable_ecr` is true, THE ECR_Module SHALL output the repository URL as `ecr_repository_url`.
2. WHERE `enable_ecr` is true, THE ECR_Module SHALL output the repository ARN as `ecr_repository_arn`.
3. WHERE `enable_ecr` is false, THE ECR_Module SHALL output null for the repository URL.
4. WHERE `enable_ecr` is false, THE ECR_Module SHALL output null for the repository ARN.

### Requirement 7: Encryption at Rest

**User Story:** As a security engineer, I want images encrypted at rest, so that stored container layers are protected.

#### Acceptance Criteria

1. WHERE `enable_ecr` is true, WHEN an ECR repository is created, THE ECR_Module SHALL configure the repository with encryption type `AES256` (AWS-managed server-side encryption) for all images at rest.
2. WHERE `enable_ecr` is true, THE ECR_Module SHALL set the encryption configuration at repository creation time such that it cannot be modified after the repository exists.
3. WHERE `enable_ecr` is false, THE ECR_Module SHALL not create any ECR repository or associated encryption configuration.

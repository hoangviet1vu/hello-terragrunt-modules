# AGENTS.md

Guidelines for AI agents working on this repository.

## Tech Stack

- **Terraform** — Infrastructure as Code
- **Terragrunt** — Terraform wrapper for DRY configurations
- **AWS** — Primary cloud provider (S3, DynamoDB, ECR)

## Project Structure

```
├── main.tf
├── version.tf
├── modules/
│   └── aws/
│       ├── main.tf
│       ├── <component>.tf   // e.g. s3.tf, network.tf, ecr.tf, dynamodb.tf
│       ├── variables.tf
│       └── outputs.tf
│   └── azure/
│       └── ...
```

- `main.tf` — Root module entry point
- `version.tf` — Provider and Terraform version constraints
- `modules/aws/<component>.tf` — One file per AWS resource type (S3, Network, ECR, DynamoDB)
- `modules/aws/variables.tf` — Input variables for the AWS module
- `modules/aws/outputs.tf` — Output values from the AWS module

## Coding Standards

### Formatting

Use `terraform fmt` to format all `.tf` source files:

```sh
terraform fmt -recursive
```

### Linting

Use `tflint` for checkstyle validation:

```sh
tflint --recursive
```

### Workflow

After writing or modifying Terraform code, always:

1. **Format** — Run `terraform fmt -recursive` to ensure consistent style.
2. **Lint** — Run `tflint --recursive` to catch errors and enforce best practices.

Both steps must pass before committing.

## Conventions

- Resource names are **lowercased** (required by S3 and ECR).
- Feature resources are controlled by `enable_*` boolean variables (e.g. `enable_dynamodb`, `enable_ecr`).
- Naming pattern: `<tenant>-<env>-<resource_suffix>`.
- This repo is consumed via git tags — never reference a moving branch for real environments.

# Design — Project Layout

## Directory Structure

```
├── main.tf                   # Root module entry point
├── version.tf                # Terraform and provider version constraints
├── modules/
│   └── aws/
│       ├── main.tf           # AWS module entry point
│       ├── s3.tf             # S3 bucket resource
│       ├── dynamodb.tf       # DynamoDB table resource
│       ├── ecr.tf            # ECR repository resource
│       ├── network.tf        # VPC, subnets, security groups
│       ├── variables.tf      # Input variables
│       └── outputs.tf        # Output values
│   └── azure/
│       ├── main.tf
│       ├── <component>.tf
│       ├── variables.tf
│       └── outputs.tf
```

## Design Principles

- **One file per resource type** — Each cloud component gets its own `.tf` file (e.g. `s3.tf`, `ecr.tf`).
- **Shared variables and outputs** — A single `variables.tf` and `outputs.tf` per module keeps the interface clear.
- **Provider separation** — AWS and Azure modules live in separate directories under `modules/`.
- **Root module as passthrough** — The root `main.tf` composes submodules and exposes their outputs.

## Module Interface Pattern

```hcl
# variables.tf
variable "tenant_name" { type = string }
variable "environment" { type = string }
variable "enable_dynamodb" { type = bool, default = false }
variable "enable_ecr" { type = bool, default = false }

# outputs.tf
output "s3_bucket_name" { value = aws_s3_bucket.this.id }
output "dynamodb_table_name" { value = try(aws_dynamodb_table.this[0].name, null) }
```

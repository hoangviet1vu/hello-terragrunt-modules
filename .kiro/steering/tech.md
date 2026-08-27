# Tech Stack

## Infrastructure as Code

- **Terraform** — Declarative infrastructure provisioning. All resources are defined in `.tf` files.
- **Terragrunt** — Thin wrapper around Terraform for DRY configurations, remote state management, and environment orchestration.

## Cloud Providers

- **AWS** — Primary cloud provider (S3, DynamoDB, ECR, VPC)
- **Azure** — Secondary cloud provider (future/parallel support)

## Tools

| Tool            | Purpose                        |
|-----------------|--------------------------------|
| `terraform fmt` | Source code formatting         |
| `tflint`        | Linting and checkstyle         |
| `git tags`      | Module versioning and releases |

## Language

- HCL (HashiCorp Configuration Language) for all Terraform and Terragrunt files.

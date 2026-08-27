# Product Context

This repository provides reusable Terraform modules for defining basic cloud infrastructure components using Terraform and Terragrunt.

## Purpose

Define cloud resources (S3, DynamoDB, ECR, Networking) as composable, versioned Terraform modules that can be consumed by a separate "live" repository via git tags.

## Key Concepts

- **Tenant-based isolation** — Resources are scoped per tenant and environment.
- **Feature flags** — Optional resources are controlled by `enable_*` boolean variables.
- **Versioned releases** — Modules are pinned by git tag, allowing each environment to advance independently.

## Supported Resources

| Resource       | Purpose                          |
|----------------|----------------------------------|
| S3 bucket      | Object storage                   |
| DynamoDB table | NoSQL key-value store            |
| ECR repository | Container image registry         |
| Networking     | VPC, subnets, security groups    |

## Naming Convention

All resource names follow the pattern `<tenant>-<env>-<suffix>` and are lowercased.

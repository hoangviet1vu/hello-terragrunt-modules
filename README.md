# hello-terragrunt-modules

Reusable Terraform modules for the tenant platform. Consumed by
[hello-terragrunt-live](https://github.com/hoangviet1vu/hello-terragrunt-live).

## Modules

### `tenant-base`

Creates, for a given `tenant_name` + `environment`:

| Resource       | Name                     | Controlled by            |
|----------------|--------------------------|--------------------------|
| S3 bucket      | `<tenant>-<env>-bucket`  | always                   |
| DynamoDB table | `<tenant>-<env>-dtbl`    | `enable_dynamodb` (bool) |
| ECR repository | `<tenant>-<env>-ecr`     | `enable_ecr` (bool)      |

Names are lowercased (S3 / ECR require it).

## Versioning — this is the whole point of the split

The live repo pins each environment to a **git tag** of this repo:

    source = "git::https://github.com/hoangviet1vu/hello-terragrunt-modules.git//tenant-base?ref=v1.0.0"

Release flow:

1. Make a change, merge to `main`.
2. Tag it:  `git tag v1.1.0 && git push origin v1.1.0`
3. In the live repo, bump `?ref=v1.1.0` on **dev** only and apply.
4. Once proven, bump test, then prod. Each env moves on its own schedule.

Never point a `source` at a moving branch (`?ref=main`) for anything real —
you lose the ability to know which version an environment is running.
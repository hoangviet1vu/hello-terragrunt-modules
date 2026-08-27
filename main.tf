module "aws" {
  source          = "./modules/aws"
  tenant_name     = var.tenant_name
  environment     = var.environment
  enable_dynamodb = var.enable_dynamodb
  enable_ecr      = var.enable_ecr
}

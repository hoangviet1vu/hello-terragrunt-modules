module "aws" {
  source      = "./modules/aws"
  tenant_name = var.tenant_name
  environment = var.environment
}

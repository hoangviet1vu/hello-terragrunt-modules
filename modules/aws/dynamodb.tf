locals {
  dynamodb_table_name = lower("${var.tenant_name}-${var.environment}-dtbl")
}

resource "aws_dynamodb_table" "this" {
  count = var.enable_dynamodb ? 1 : 0

  name         = local.dynamodb_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "PK"

  attribute {
    name = "PK"
    type = "S"
  }

  tags = {
    Tenant      = var.tenant_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

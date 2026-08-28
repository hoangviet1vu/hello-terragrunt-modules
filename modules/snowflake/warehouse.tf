locals {
  warehouse_name = lower("${var.tenant_name}-${var.environment}-wh")
  database_name  = lower("${var.tenant_name}-${var.environment}-db")
  role_name      = lower("${var.tenant_name}-${var.environment}-role")
}

resource "snowflake_warehouse" "this" {
  count = var.enable_snowflake ? 1 : 0

  name           = local.warehouse_name
  warehouse_size = upper(var.warehouse_size)
  comment        = "Managed by terraform for ${var.tenant_name}/${var.environment}"
}

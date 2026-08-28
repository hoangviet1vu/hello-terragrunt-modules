resource "snowflake_database" "this" {
  count = var.enable_snowflake ? 1 : 0

  name    = local.database_name
  comment = "Managed by terraform for ${var.tenant_name}/${var.environment}"
}

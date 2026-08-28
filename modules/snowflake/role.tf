resource "snowflake_account_role" "this" {
  count = var.enable_snowflake ? 1 : 0

  name    = local.role_name
  comment = "Managed by terraform for ${var.tenant_name}/${var.environment}"
}

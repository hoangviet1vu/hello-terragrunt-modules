# Grant privileges on the database to the account role.
# This is the "grant role into database" step: the role receives the
# configured privileges (USAGE by default) on the created database.
resource "snowflake_grant_privileges_to_account_role" "database" {
  count = var.enable_snowflake ? 1 : 0

  account_role_name = snowflake_account_role.this[0].name
  privileges        = var.database_privileges

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.this[0].name
  }
}

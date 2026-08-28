output "warehouse_name" {
  description = "The name of the Snowflake warehouse (null if disabled)."
  value       = try(snowflake_warehouse.this[0].name, null)
}

output "database_name" {
  description = "The name of the Snowflake database (null if disabled)."
  value       = try(snowflake_database.this[0].name, null)
}

output "role_name" {
  description = "The name of the Snowflake account role (null if disabled)."
  value       = try(snowflake_account_role.this[0].name, null)
}

output "database_grant_privileges" {
  description = "Privileges granted on the database to the account role (empty if disabled)."
  value       = try(snowflake_grant_privileges_to_account_role.database[0].privileges, [])
}

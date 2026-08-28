# tests/snowflake_conditional_creation.tftest.hcl
#
# NOTE: The Snowflake provider establishes a connection when it is configured,
# so these `plan` tests require valid Snowflake credentials to be available in
# the environment (e.g. SNOWFLAKE_ORGANIZATION_NAME, SNOWFLAKE_ACCOUNT_NAME,
# SNOWFLAKE_USER, SNOWFLAKE_PASSWORD / private key).

# Test that enable_snowflake = true creates all Snowflake resources
run "snowflake_created_when_enabled" {
  command = plan

  module {
    source = "./modules/snowflake"
  }

  variables {
    tenant_name      = "acme"
    environment      = "dev"
    enable_snowflake = true
  }

  assert {
    condition     = length(snowflake_warehouse.this) == 1
    error_message = "Warehouse should be created when enable_snowflake is true"
  }

  assert {
    condition     = length(snowflake_database.this) == 1
    error_message = "Database should be created when enable_snowflake is true"
  }

  assert {
    condition     = length(snowflake_account_role.this) == 1
    error_message = "Account role should be created when enable_snowflake is true"
  }

  assert {
    condition     = length(snowflake_grant_privileges_to_account_role.database) == 1
    error_message = "Database grant should be created when enable_snowflake is true"
  }
}

# Test that enable_snowflake = false produces no Snowflake resources
run "snowflake_not_created_when_disabled" {
  command = plan

  module {
    source = "./modules/snowflake"
  }

  variables {
    tenant_name      = "acme"
    environment      = "dev"
    enable_snowflake = false
  }

  assert {
    condition     = length(snowflake_warehouse.this) == 0
    error_message = "Warehouse should not be created when enable_snowflake is false"
  }

  assert {
    condition     = length(snowflake_database.this) == 0
    error_message = "Database should not be created when enable_snowflake is false"
  }

  assert {
    condition     = length(snowflake_account_role.this) == 0
    error_message = "Account role should not be created when enable_snowflake is false"
  }

  assert {
    condition     = length(snowflake_grant_privileges_to_account_role.database) == 0
    error_message = "Database grant should not be created when enable_snowflake is false"
  }
}

# Test that enable_snowflake defaults to false when not provided
run "snowflake_defaults_to_disabled" {
  command = plan

  module {
    source = "./modules/snowflake"
  }

  variables {
    tenant_name = "acme"
    environment = "dev"
  }

  assert {
    condition     = length(snowflake_warehouse.this) == 0
    error_message = "Warehouse should not be created when enable_snowflake is not provided (defaults to false)"
  }
}

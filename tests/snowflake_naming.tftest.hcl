# tests/snowflake_naming.tftest.hcl
#
# NOTE: Requires valid Snowflake credentials in the environment (see
# snowflake_conditional_creation.tftest.hcl for details).

# Test Snowflake resource naming convention: <tenant>-<env>-<suffix>, lowercased
run "valid_inputs_produce_correct_names" {
  command = plan

  module {
    source = "./modules/snowflake"
  }

  variables {
    tenant_name      = "acme"
    environment      = "prod"
    enable_snowflake = true
  }

  assert {
    condition     = snowflake_warehouse.this[0].name == "acme-prod-wh"
    error_message = "Warehouse name should be 'acme-prod-wh', got '${snowflake_warehouse.this[0].name}'"
  }

  assert {
    condition     = snowflake_database.this[0].name == "acme-prod-db"
    error_message = "Database name should be 'acme-prod-db', got '${snowflake_database.this[0].name}'"
  }

  assert {
    condition     = snowflake_account_role.this[0].name == "acme-prod-role"
    error_message = "Role name should be 'acme-prod-role', got '${snowflake_account_role.this[0].name}'"
  }
}

# Test mixed-case inputs are lowercased
run "mixed_case_inputs_are_lowercased" {
  command = plan

  module {
    source = "./modules/snowflake"
  }

  variables {
    tenant_name      = "AcMe"
    environment      = "Prod"
    enable_snowflake = true
  }

  assert {
    condition     = snowflake_warehouse.this[0].name == "acme-prod-wh"
    error_message = "Warehouse name should be lowercased to 'acme-prod-wh', got '${snowflake_warehouse.this[0].name}'"
  }
}

# Test the database grant targets the created database with the expected privileges
run "database_grant_is_wired_correctly" {
  command = plan

  module {
    source = "./modules/snowflake"
  }

  variables {
    tenant_name         = "acme"
    environment         = "dev"
    enable_snowflake    = true
    database_privileges = ["USAGE", "CREATE SCHEMA"]
  }

  assert {
    condition     = snowflake_grant_privileges_to_account_role.database[0].on_account_object[0].object_type == "DATABASE"
    error_message = "Grant should target a DATABASE object"
  }

  assert {
    condition     = contains(snowflake_grant_privileges_to_account_role.database[0].privileges, "USAGE")
    error_message = "Grant should include the USAGE privilege"
  }
}

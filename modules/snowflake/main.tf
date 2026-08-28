# Snowflake module entry point
# Resources are defined in individual files (warehouse.tf, database.tf, role.tf, grants.tf).
#
# The whole set of Snowflake resources is gated behind the `enable_snowflake`
# feature flag, mirroring the enable_dynamodb / enable_ecr pattern used by the
# AWS module.

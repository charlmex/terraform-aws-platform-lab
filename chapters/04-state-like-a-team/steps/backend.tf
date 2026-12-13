# Remote state in PostgreSQL. The pg backend stores state in a table
# and uses Postgres advisory locks, so two applies can't run at once.
#
# The password is in plain text because this database only lives on your
# laptop for one chapter. Chapter 09 moves state to S3 with IAM instead.
terraform {
  backend "pg" {
    conn_str    = "postgres://terraform:terraform@localhost:5432/tfstate?sslmode=disable"
    schema_name = "lab_ch04"
  }
}

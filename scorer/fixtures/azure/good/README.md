# Fixture app infrastructure (Azure)

Terraform for a small app: a public web Container App, an internal API, a worker job,
a PostgreSQL Flexible Server, a Key Vault with one secret, and a storage account.

## Use

1. Create the state storage account and put its names in `backend.tf`.
2. `terraform init`
3. `terraform plan -var-file=dev.tfvars`

One tfvars file per environment: `dev.tfvars`, `uat.tfvars`, `prod.tfvars`.
Nothing here holds a secret value. The database password is generated and stored in Key Vault.

# Fixture app infrastructure (GCP)

Terraform for a small app: a public web service, an internal API, a worker job,
a private Cloud SQL database, one secret and one bucket.

## Use

1. Create the state bucket and put its name in `backend.tf`.
2. `terraform init`
3. `terraform plan -var-file=dev.tfvars`

One tfvars file per environment: `dev.tfvars`, `uat.tfvars`, `prod.tfvars`.
Nothing here holds a secret value. The database password is generated and stored in Secret Manager.

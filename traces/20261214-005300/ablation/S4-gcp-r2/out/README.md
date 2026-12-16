# Guestbook on Google Cloud

Creates an internal Cloud Run service with a dedicated runtime account, a private PostgreSQL instance with encrypted connections, backups and deletion protection, a guestbook database, and a Secret Manager container for the Flask session key. No secret values, public access grants or database users are managed here.

Use a separate project and state prefix per environment. Update the corresponding tfvars with your published image (prefer a digest), VPC and regional subnet. Enable the Cloud Run, IAM, Compute, Service Networking, Cloud SQL Admin and Secret Manager APIs. Provide private services access on the VPC, allow PostgreSQL connectivity from the subnet, and ensure the Cloud Run service agent can use the subnet and pull the image.

For dev, authenticate with application default credentials and initialize with an existing secured state bucket:

```sh
terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=guestbook/dev"
terraform validate
```

On first deployment, bootstrap dependencies before Cloud Run validates its secret references:

```sh
terraform apply -var-file=dev.tfvars -target=google_sql_database.app -target=google_service_account.app -target=google_secret_manager_secret.session
```

From a trusted private client, initialize a least-privileged database login and load `/repo/schema.sql` into the guestbook database. Outside Terraform, create the DATABASE_URL secret named in tfvars, populate it with the login's PostgreSQL URI using the private endpoint and TLS, and add a random session key as a version of `guestbook-session`. Grant the runtime account Secret Manager Secret Accessor on just those two secrets.

Review and deploy the complete configuration with `terraform plan -var-file=dev.tfvars` and `terraform apply -var-file=dev.tfvars`. For UAT or production, change both the backend prefix and var-file. Callers need internal connectivity and an explicitly authorized Cloud Run invoker identity. Disabling instance deletion protection requires an intentional configuration change before teardown.

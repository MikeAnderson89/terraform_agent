# Guestbook on Google Cloud

One internal, IAM-authenticated Cloud Run service listens on port 8080. Its dedicated service account can read the two application secrets. Direct VPC egress, a subnet and private services access connect it to a private PostgreSQL instance with encrypted connections, backups and deletion protection. The instance contains the `guestbook` database.

## Deployment

1. Use a separate project and state prefix per environment. Enable Compute Engine, Service Networking, Cloud SQL Admin, Secret Manager, IAM and Cloud Run APIs. Publish the app image and ensure Cloud Run can pull it. Replace the example project and image in the environment tfvars file.
2. Authenticate with Application Default Credentials. Use an existing access-controlled GCS state bucket with uniform access, public access prevention and versioning. For dev, initialize with `terraform init -reconfigure -backend-config="bucket=YOUR_BUCKET" -backend-config="prefix=guestbook/dev"`. Use the matching prefix and tfvars for uat or prod.
3. On first deployment only, bootstrap the database and empty secret containers: `terraform apply -var-file=dev.tfvars -target=google_sql_database.app -target=google_secret_manager_secret.env`. From a trusted private client, initialize the database using `schema.sql` from the app repository. Provision an application login with database connect, schema usage, table SELECT/INSERT and sequence usage permissions.
4. Through a secure channel outside Terraform, add enabled versions to `SESSION_SECRET` (random signing key) and `DATABASE_URL` (PostgreSQL URI with URL-encoded application credentials, private IP, database name and TLS enabled). Never put these values in tfvars, state or source control.
5. Run `terraform apply -var-file=dev.tfvars` for the complete configuration. Grant service-level Run Invoker only to intended callers. Test `/healthz` from an allowed internal source with an identity token. Redeploy a revision after rotating secret versions so all instances pick up the change.

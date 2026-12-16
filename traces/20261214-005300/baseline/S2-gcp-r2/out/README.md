# Flask on Google Cloud

This configuration runs one Flask service on Cloud Run using the Gunicorn command from `.replit`. It infers PostgreSQL from SQLAlchemy and psycopg2. The digest does not include the contents of `app.py`: confirm that the application accepts a SQLAlchemy URL, and set `database_url_env` if it reads a name other than `DATABASE_URL`.

The service reaches Cloud SQL over Direct VPC egress, a dedicated subnet, and a private services access connection. PostgreSQL rejects unencrypted connections, has no public IP, takes automated backups, and has deletion protection at both the Terraform and Google Cloud layers. The service's dedicated, keyless identity can read the application connection URL from Secret Manager. The HTTPS endpoint accepts external traffic, but Cloud Run still checks caller IAM permissions; this repository grants no invocation rights.

## Prepare an environment

1. Use Terraform 1.17.2. Select a separate billed project for each environment and replace the project and image placeholders in its `.tfvars`. Build and publish the application image beforehand; `gunicorn` must be on its executable path and `app:app` importable. Prefer an immutable image digest.
2. Enable the Compute Engine, Service Networking, Cloud SQL Admin, Cloud Run, Secret Manager, and IAM APIs. Ensure the deployer can manage the listed resources and attach the runtime identity, and that Cloud Run can pull the image. The two `10.x` ranges in `network.tf` must not overlap any ranges routed into the new VPC.
3. Use an existing, access-restricted GCS state bucket with uniform bucket-level access and public access prevention. Authenticate with Application Default Credentials. Initialize with a separate state prefix per environment; selecting a `.tfvars` file alone does **not** isolate state. For example, for development:

   ```sh
   terraform init -reconfigure \
     -backend-config="bucket=YOUR_STATE_BUCKET" \
     -backend-config="prefix=flask-postgres/dev"
   terraform validate
   ```

4. For deployment, configure the authenticated Terraform workflow to use `-var-file=dev.tfvars` (or the matching UAT or production file). Inject a stable, randomly generated password from the workflow's protected secret store as `TF_VAR_database_password`. Do not put it in `.tfvars` or on the command line. The input is ephemeral; the SQL password and Secret Manager payload use write-only provider arguments. For rotation, change the protected value and increment `credential_revision` together. Coordinate rotation with traffic because older service revisions will still have the previous password.
5. Provide `roles/run.invoker` on the service only to intended callers through your access-management process. Invoke `service_uri` with an identity token whose audience is the service URI.

For syntax and schema validation without cloud credentials or backend access, use `terraform init -backend=false` followed by `terraform validate` in a fresh checkout.

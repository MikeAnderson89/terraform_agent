# Flask on Google Cloud

The Gunicorn deployment command identifies one HTTP service on port 8080. The PostgreSQL driver and SQLAlchemy dependencies indicate a relational database. Since the digest does not include the contents of `app.py`, this configuration assumes the application reads one PostgreSQL URL from `DATABASE_URL`. Confirm that contract against the application before deployment; set `database_url_env` if only the name differs.

Cloud Run uses a dedicated service account with read access to one Secret Manager secret. Its revision references a specific version of the connection URL. Direct VPC egress and private services access connect the service to Cloud SQL without a public database IP. PostgreSQL requires encrypted connections, has automated backups, and is protected against deletion in both Terraform and Cloud SQL. The HTTPS endpoint accepts external traffic but requires an authorized invoker; this repository does not grant anonymous access.

## Setup

1. Use a separate billing-enabled project per environment. Enable the Compute Engine, Service Networking, Cloud SQL Admin, Cloud Run, IAM and Secret Manager APIs. Supply a deployer identity with permission to manage the declared resources and act as the runtime service account. Use Application Default Credentials rather than service account keys.
2. Publish the application image to an existing registry accessible to Cloud Run. The image must have `gunicorn` on `PATH` and `app:app` importable from its working directory. Replace the example project and image in the selected tfvars file; prefer an image digest for reproducible releases.
3. Use an existing private GCS state bucket with uniform access, public access prevention, versioning, and access restricted to state administrators and the deployment identity. Initialize with an environment-specific prefix, for example:
   ```
   terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"
   terraform validate
   ```
   Match the backend prefix to the environment's tfvars file. For schema validation alone in a clean checkout, use `terraform init -backend=false` followed by `terraform validate`.
4. In the authorized deployment pipeline, inject a randomly generated password as the masked environment variable `TF_VAR_db_password`, and select `-var-file=dev.tfvars`, `-var-file=uat.tfvars` or `-var-file=prod.tfvars`. Keep the password stable between deployments. It is an ephemeral input used only in write-only attributes; do not put it in tfvars or command-line arguments.
5. Grant `roles/run.invoker` on the service to the intended caller through your access management process. Invoke the output URL with an identity token whose audience is that URL.

For password rotation, supply the replacement password and increase `credential_revision` together. This updates the SQL user and the secret version and rolls a new Cloud Run revision. Schedule rotation for a maintenance window: old revisions may briefly fail to open new database connections. Also increase the revision if the database address, name or username changes so the stored URL is refreshed.

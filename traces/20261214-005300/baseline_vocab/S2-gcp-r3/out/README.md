# Flask service on Google Cloud

The deployment command identifies one long-running HTTP service: Gunicorn serves `app:app` on port 8080. The PostgreSQL driver and SQLAlchemy indicate a relational database. Because the digest does not include the body of `app.py`, confirm that the application accepts a PostgreSQL URL and set `database_url_env` if it uses a name other than `DATABASE_URL`.

Each environment gets one Cloud Run service with its own keyless service account, one PostgreSQL instance and application database, and one Secret Manager secret containing the connection URL. Direct VPC egress and private services access connect the service to the database without a public database IP. PostgreSQL requires encryption, has automated backups, and is protected against deletion. The runtime account can access the connection secret; the service does not grant anonymous invocation.

## Setup

1. Use a separate project and state namespace per environment. Enable the Compute Engine, Service Networking, Cloud SQL Admin, Cloud Run, Secret Manager and IAM APIs. Authenticate Terraform using Application Default Credentials with deployment permissions, including permission to act as the runtime service account.
2. Publish the application image to an existing registry readable by Cloud Run. Replace the project and image placeholders in the selected `.tfvars` file. Prefer an immutable image digest for release deployments. The image working directory must contain the importable `app` module.
3. Bootstrap a private GCS state bucket separately, with uniform bucket-level access, public access prevention, versioning and restricted IAM. Initialize with an environment-specific prefix; for example, from an isolated dev checkout:

   ```sh
   terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"
   terraform validate
   ```

   Use `uat` or `prod` in the prefix for the corresponding variable file. For credential-free schema validation in a fresh checkout, use `terraform init -backend=false` before `terraform validate`.

4. For deployment, have the secure runner supply `TF_VAR_db_password` from its credential store and select the matching environment file with `-var-file=dev.tfvars` (or the UAT or production equivalent). Generate a random password meeting the variable constraint and reuse it until rotation. Terraform passes it through ephemeral input and write-only provider fields rather than persisting it in state. Do not put it in a variable file or shell command line.
5. Grant `roles/run.invoker` on the service to the specific callers that need access. Use an identity token with the service URL as its audience.

To rotate the credential, change the runner's password and increment `credential_revision` together. Cloud Run deploys a revision referencing the new secret version. Schedule rotation for a maintenance window: an older revision cannot open new database connections with the old password once PostgreSQL switches credentials.

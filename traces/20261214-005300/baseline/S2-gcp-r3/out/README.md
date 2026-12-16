# Flask service on Google Cloud

One Cloud Run service starts Gunicorn with `app:app` on port 8080. Its HTTPS endpoint accepts external traffic but requires an authenticated caller with invocation permission. The configuration does not grant anonymous access.

The psycopg2 and SQLAlchemy dependencies indicate PostgreSQL. The service reaches Cloud SQL through Direct VPC egress, a regional subnet, and a private services access connection. The database has no public IP, rejects unencrypted connections, takes automated backups, and has deletion protection at both the Terraform and Google Cloud layers.

The service runs as its own keyless identity. It can read the application database URL from one Secret Manager secret. It connects directly with a PostgreSQL login, so it needs no Cloud SQL API role. Because the digest omits the contents of `app.py`, confirm the URL environment variable against the actual code; it defaults to `DATABASE_URL`.

## Setup

1. Use Terraform 1.17.2. Prepare a billed project per environment with the Compute Engine, Service Networking, Cloud SQL Admin, Cloud Run, IAM, and Secret Manager APIs enabled.
2. Build and publish the app image with its listed Python dependencies. Make it available to Cloud Run and replace the project and image placeholders in the environment file. Prefer an immutable image digest.
3. For syntax and provider-schema validation without accessing remote state, use `terraform init -backend=false` followed by `terraform validate`.
4. For deployment, authenticate with Application Default Credentials. Use an existing access-controlled GCS state bucket with uniform access, public access prevention, and versioning. Initialize with a separate backend prefix for each environment, for example `terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"`. Always pair that prefix with the matching `-var-file=dev.tfvars` (or the corresponding UAT or production file). Variable files alone do not isolate state.
5. Have the deployment system inject `TF_VAR_db_password` from a protected credential source. Use a separately generated random password per environment and retain it in that source for subsequent runs. The ephemeral input feeds write-only provider arguments, not Terraform state or outputs. Do not put the password in a variable file or command line.
6. Use your normal reviewed Terraform deployment workflow. To rotate the password, change the injected value and increment `credential_revision` together. This updates the login and publishes a new secret version referenced by a new Cloud Run revision. Schedule rotation for a maintenance window: old containers cannot establish new connections with the retired password.

To call the service, use its `service_url` output and an identity token for that URL from a principal authorized to invoke it. Database schema initialization, if needed, is application-specific; no migration job is inferred from the digest.

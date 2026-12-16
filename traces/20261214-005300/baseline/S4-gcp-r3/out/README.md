# Flask service on Google Cloud

The repository deploys one Cloud Run service running `gunicorn --bind 0.0.0.0:8080 app:app`. The `psycopg2` dependency and `schema.sql` indicate PostgreSQL. The database is a private-IP Cloud SQL instance with required TLS, automated backups and deletion protection. Cloud Run reaches it over Direct VPC egress, a regional subnet and a private services access connection.

The service has a dedicated runtime account with read access to one Secret Manager secret: the PostgreSQL URI for the generated database login. The digest does not include the body of `app.py`; confirm it accepts a connection URI and set `database_url_env` if it reads a name other than `DATABASE_URL`. The HTTPS endpoint accepts external traffic but requires an authorized Cloud Run invoker. No anonymous access is granted.

## Use

1. Select a billing-enabled project per environment. Enable the Compute Engine, Service Networking, Cloud SQL Admin, Cloud Run, IAM and Secret Manager APIs. The deployer needs permission to manage the declared resources and attach the runtime account.
2. Supply a Linux container image containing the application and its Python dependencies, with `gunicorn` on `PATH` and `app` importable. Use an existing registry readable by the Cloud Run service agent. Replace the project and image placeholders in the chosen `.tfvars`; prefer an immutable image digest.
3. Supply an existing, access-restricted GCS state bucket. State contains generated credentials; restrict access to all object versions and do not export state to logs. Authenticate Terraform using Application Default Credentials.
4. For a credentials-free configuration check, use `terraform init -backend=false` followed by `terraform validate` with the specified providers available. For deployment, initialize the actual backend with an environment-specific prefix, for example `terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"`. Use a separate working directory or checkout and a distinct prefix for each environment. A `.tfvars` file alone does not isolate state.
5. In the authorized deployment workflow, select the matching variable file with `-var-file=dev.tfvars` (or its UAT/production counterpart). Initialize the tables from the application repository's `schema.sql` using an authorized PostgreSQL client with private network reachability before serving database-backed requests. Terraform creates the database, not its tables.
6. Invoke `service_uri` with an ID token for an authorized caller using the service URL as audience. The repository does not assume which callers should receive invoker access.

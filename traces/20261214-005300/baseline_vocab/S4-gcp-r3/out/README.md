# Flask on Cloud Run with private PostgreSQL

| Capability | What this repository creates |
| --- | --- |
| Container runtime | One Cloud Run service running Gunicorn on port 8080 as a dedicated service account. Its HTTPS endpoint accepts external traffic but requires IAM-authenticated invocation. |
| Relational database | One Cloud SQL PostgreSQL instance and application database. Cloud Run connects directly over a regional subnet and private services access. SQL has no public IP, requires TLS, and has backups, point-in-time recovery and deletion protection. |
| Secret store | One Secret Manager secret: the database connection URI, including the application database user's password. The service account has access to this secret only; the revision references a specific secret version. |

The deployment command establishes the HTTP entry point. `psycopg2-binary` and `schema.sql` indicate PostgreSQL. The digest lists but does not show `app.py`, so verify the connection contract before deploying: the assumed input is a PostgreSQL URI in `DATABASE_URL`. Change `database_url_env` if the image expects a different variable name. The SQL file alone does not establish a migration workload or schedule.

## Preparation

1. Use a separate project per environment. Enable billing and the Compute Engine, Service Networking, Cloud SQL Admin, IAM, Cloud Run and Secret Manager APIs. Use deployment credentials authorized to create the declared resources and attach the runtime service account.
2. Package `app.py` and its dependencies in a Linux container with `gunicorn` on its executable path and `app.py` importable from its working directory. Publish it to an existing registry accessible to Cloud Run. Replace the sample project and image in each tfvars file; prefer an immutable image digest.
3. Use an existing, access-restricted GCS state bucket with versioning, uniform bucket-level access and public access prevention. Replace the backend placeholder or override it during initialization. Backend storage is not application object storage.
4. Keep a randomly generated database password in the deployment secret system and inject it as `TF_VAR_db_password` in credentialed runs. Do not place it in a tfvars file or command line. Terraform uses an ephemeral input and write-only provider attributes.

## Validation and environment selection

For schema validation without cloud credentials, in a clean checkout:

```sh
terraform init -backend=false
terraform validate
```

For a credentialed deployment, initialize the remote backend with a distinct prefix for the selected environment. For example, for development:

```sh
terraform init -reconfigure \
  -backend-config="bucket=YOUR_EXISTING_STATE_BUCKET" \
  -backend-config="prefix=flask-postgres/dev"
```

Use `-var-file=dev.tfvars` in the matching deployment workflow. Use corresponding prefixes and variable files for UAT and production; a tfvars file does not itself isolate state.

## Operation

- Before serving database-backed requests, initialize the database with the application's `schema.sql` using an authorized database session with private network access. Ensure the application user has the required privileges on the resulting tables.
- Authorize specific callers with `roles/run.invoker` on the service. They must present an identity token for the service URL. No anonymous invocation or application-level identity provider is configured.
- To rotate the database credential, update the injected password and increment `credential_revision` together. This changes the SQL password and rolls out a service revision using the new secret version. Coordinate the rollout: old instances cannot open new connections with the previous password after the database changes.
- SQL deletion protection is enabled both in Terraform and on the instance. Decommissioning requires an explicit protection change first.

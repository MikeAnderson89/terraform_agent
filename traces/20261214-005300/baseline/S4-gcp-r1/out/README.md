# Flask on Cloud Run with private PostgreSQL

The Gunicorn entry point maps to one Cloud Run service listening on port 8080. The PostgreSQL driver and schema file indicate a relational database. The service connects to Cloud SQL over direct VPC egress, a regional subnet, and private services access. PostgreSQL refuses unencrypted connections, has no public IP, takes automated backups, and has deletion protection.

Cloud Run accepts external HTTPS traffic but requires authenticated invocations; there is no anonymous IAM grant. Its dedicated service account can read the connection URI from one Secret Manager secret. Direct PostgreSQL connections use the database login, not a Google service account key.

## Before deployment

- Use a separate existing project for each environment. Enable Compute Engine, Service Networking, Cloud SQL Admin, Secret Manager, IAM, and Cloud Run APIs. Use application default credentials with permission to create the declared resources and attach the runtime identity.
- Publish an application image containing `app.py` and its Python dependencies, with `gunicorn` on `PATH`. Replace the example project and image in the selected tfvars file. Ensure Cloud Run can pull the image.
- The digest does not include the contents of `app.py` or `schema.sql`. Confirm that the application reads a PostgreSQL URI; set `dsn_env_name` if its variable is not `DATABASE_URL`. If the application does not initialize its tables, have a database administrator load `schema.sql` over an authorized private connection and grant the application login the required table privileges. No migration job is inferred.
- Supply `TF_VAR_db_password` from a deployment secret store, using a distinct random password per environment. The input is ephemeral and both destinations use write-only attributes. Do not place the password in tfvars, shell history, or backend configuration.

## Initialization and validation

For offline configuration validation with the provider available locally:

```sh
terraform init -backend=false
terraform validate
```

For a credentialed deployment, initialize the GCS backend with an existing access-restricted state bucket. Isolate state by environment; selecting a tfvars file alone does **not** select state. For example, from the dev working directory:

```sh
terraform init -reconfigure \
  -backend-config="bucket=YOUR_STATE_BUCKET" \
  -backend-config="prefix=flask-postgres/dev"
```

Use `-var-file=dev.tfvars` in the authorized deployment workflow. Use separate working directories and corresponding prefixes and variable files for UAT and production. Invoke the returned service URI using an identity token from a caller with `roles/run.invoker` on the service.

For password rotation, supply the new password and increment `credential_revision` together. Coordinate the rollout because old revisions use the previous credential. Both Terraform-side and Cloud SQL deletion protection must be deliberately disabled before decommissioning the instance.

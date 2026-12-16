# Flask service on Azure

The Gunicorn deployment command identifies one HTTP workload on port 8080. `psycopg2` and `schema.sql` indicate PostgreSQL. This repository creates one externally accessible HTTPS Container App, its dedicated managed identity, a Container Apps environment, a private PostgreSQL Flexible Server and database, and Key Vault storage for **one runtime secret**: the database URI. The server keeps seven days of backups and uses Azure's default enforced secure transport. Delegated subnets and linked private DNS let the app reach the database without a public database endpoint.

The digest does not include the contents of `app.py`, `schema.sql` or the application README. The assumed database interface is a psycopg2-compatible URI in `DATABASE_URL`; set `database_url_env_name` if the actual code uses another name. A schema file alone does not establish a migration workload. No job, schedule, separately hosted frontend, application telemetry sink or other application service is provisioned.

## Validate without Azure credentials

With Terraform 1.17.2 and the specified provider available:

```sh
terraform init -backend=false
terraform validate
```

## Deployment inputs and state

- Use an existing private Azure Blob state container. Replace the backend placeholders during initialization with `-backend-config` overrides. Use a distinct `key=flask/<environment>.tfstate` matching the selected `<environment>.tfvars` and reinitialize with `-reconfigure` when switching. Authenticate using Entra ID with blob data access. The state store is an infrastructure prerequisite, not application object storage.
- Set `ARM_SUBSCRIPTION_ID` and authenticate the AzureRM provider. The deploying principal needs permission to create the resources and their scoped role assignments. Azure RBAC grants may take time to propagate before secret creation or revision startup.
- Select exactly one environment file using `-var-file`. Supply `TF_VAR_name_prefix` with a globally distinctive prefix and `TF_VAR_image` with the published application image, preferably pinned by digest. The image must be pullable without registry credentials and include the application and `requirements.txt` dependencies in its working environment.
- Inject distinct `TF_VAR_pg_admin_password` and `TF_VAR_pg_app_password` values through the deployment system's secret manager. Use strong Azure-compatible passwords. Both inputs are ephemeral and passed through write-only resource arguments. The administrator password is never given to the container. Do not put passwords in shell history, tfvars, backend configuration or source control.

## Database bootstrap and rotation

Terraform manages the database, not SQL roles or tables. As part of release bootstrap, connect as `pgops` over TLS from an authorized private network path. Create the `flask_runtime` login using the same application password supplied to the deployment (for example, use the interactive `psql` password prompt via `\password flask_runtime` after creating the role). Apply the application's `schema.sql` to `flaskapp` as an operator. Grant the runtime login database connection, schema usage, and only the table and sequence privileges required by `app.py`; do not grant server administration. Complete bootstrap before directing clients to the service. If the image connects to PostgreSQL during startup, stage the database and secret resources first and release the Container App after bootstrap.

Increment the corresponding password revision when changing a write-only input. Coordinate application password rotation with the SQL login change and Container Apps' refresh of the versionless Key Vault reference. Protect the backend and restrict access to the deployment principal, which can publish secrets to this vault.

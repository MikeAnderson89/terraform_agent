# Flask service on Azure

One HTTPS Container App runs `gunicorn --bind 0.0.0.0:8080 app:app`. The `psycopg2` dependency and `schema.sql` indicate PostgreSQL. The stack creates one application database on a private Flexible Server, with seven-day backups and Azure's encrypted-transport requirement left on. The Container Apps environment and database use separate delegated subnets in one VNet with linked private DNS.

The web service has a dedicated managed identity that reads its database URI from a purge-protected Key Vault. It connects as `flask_runtime`, not as a server administrator. There is no worker, scheduled workload, registry or application blob store.

## Prepare

- Package the application and `requirements.txt` in a publicly pullable Linux image, preferably referenced by digest. Its working directory must contain `app.py`; include a current PostgreSQL-compatible CA trust bundle and configure libpq to use it (for example via `PGSSLROOTCERT`). The URI uses `sslmode=verify-full`.
- The digest omits the contents of `app.py`, the application README and `schema.sql`. Check which environment variable carries the connection URI; `database_url_env_name` defaults to `DATABASE_URL`. If the actual app expects different connection parameters, adapt the binding before deployment.
- Choose a `deployment_code` yielding available PostgreSQL and Key Vault names. Confirm regional SKU availability and that the VNet ranges work with your private administration network. The example environments are independent networks; choose nonoverlapping ranges before interconnecting them.
- Prepare an existing private Terraform state container with restricted Entra access. Replace the placeholders in `backend.tf`. Authenticate the AzureRM provider and backend using your Azure CLI session or workload federation, and supply `ARM_SUBSCRIPTION_ID`. The deploying principal needs resource creation and scoped role assignment permissions, plus blob data access to the state container.

## Initialize and validate

For offline schema validation with the specified provider available locally:

```sh
terraform init -backend=false
terraform validate
```

For a configured backend, initialize with an environment-specific state key, for example:

```sh
terraform init -reconfigure -backend-config="key=flask/uat.tfstate"
```

Always pair the selected key with the matching `-var-file=uat.tfvars` (or the corresponding dev/prod file). Prefer separate working directories or pipelines per environment.

## Deployment inputs and database setup

Supply `deployment_code`, `image`, `database_admin_group_id` and `database_admin_group_name` from the environment's deployment settings. Inject `TF_VAR_app_db_password` and `TF_VAR_bootstrap_db_password` from a protected secret store; use distinct strong passwords meeting Azure PostgreSQL requirements. They are ephemeral inputs to write-only fields. Do not place them in tfvars, command-line arguments or logs.

Database initialization is a release step, not a Terraform command. From a host with private DNS and routing to the server, connect to the `app` database as an authorized administrator. Create the login `flask_runtime` using the same securely supplied application password. Run the repository's `schema.sql` as the schema owner and grant the runtime role only the connection, schema, table and sequence privileges the actual queries need. Do not grant administrator or schema-owner rights to the runtime role. Complete this before directing users to the service; if the application needs its schema at startup, stage the database and bootstrap step before releasing the web revision.

Coordinate changes to the runtime SQL password with the Key Vault URI and increment `credential_revision` whenever the URI changes. Increment `bootstrap_credential_revision` for a server administrator password change. Allow for Key Vault role propagation on first deployment. The web URL and private database hostname are non-secret outputs.

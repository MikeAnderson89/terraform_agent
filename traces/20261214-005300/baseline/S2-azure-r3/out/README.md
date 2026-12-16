# Flask service on Azure

One HTTPS Container App runs `gunicorn --bind 0.0.0.0:8080 app:app`. The psycopg2 and SQLAlchemy dependencies indicate PostgreSQL. The digest does not include the body of `app.py`, so confirm that the application reads a SQLAlchemy URL from `DATABASE_URL`, or set `database_url_env_name` to its actual setting.

The app has a dedicated user-assigned identity with read access to its dedicated Key Vault. A Key Vault reference supplies the runtime URL; it does not contain an administrator credential. PostgreSQL Flexible Server has private DNS, a delegated subnet separate from Container Apps, no public access, required secure transport (the Azure default), and seven days of backups. There are no workers or scheduled jobs.

## Inputs and validation

Use Terraform 1.17.2. To check the configuration without backend credentials:

```sh
terraform init -backend=false
terraform validate
```

For deployment, publish the application as an anonymously pullable Linux image. Set its working directory to the directory containing `app.py`, install `requirements.txt`, and include a current CA bundle at `/etc/ssl/certs/ca-certificates.crt` for PostgreSQL certificate verification. Supply the image reference through `TF_VAR_image`. Supply `TF_VAR_database_admin_group` as a JSON object with `object_id` and `display_name` for an existing Entra database-operator group. These are identifiers, not passwords.

Authenticate the AzureRM provider and backend with an authorized Azure session or federated identity. Set `ARM_SUBSCRIPTION_ID`. The deployment principal needs permission to create the listed resources and vault-scoped role assignments. Allow for Azure RBAC propagation when first accessing secrets.

Use a pre-existing private state container, restrict blob data access to deployment operators, and require HTTPS and TLS 1.2 or later on the state account. **State contains generated database credentials**, even though the repository and Terraform outputs do not. Override the backend placeholders and select the environment key explicitly, for example:

```sh
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_RG" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=$STATE_CONTAINER" \
  -backend-config="key=flask/uat.tfstate"
```

Use the matching `-var-file=uat.tfvars` in the deployment workflow. Repeat with distinct keys for dev and prod. The VNet ranges assume isolated environments; adjust them before deployment if they overlap a connected network.

## Database commissioning

The allowed Terraform providers manage the Azure database but not roles or grants **inside** PostgreSQL. Before serving application traffic, an operator must initialize the `flask_web` login. If the app accesses PostgreSQL during startup, stage the database and `azurerm_key_vault_secret.database_url` before deploying the app revision.

1. From a client with private routing and DNS to the database, connect to the `app` database using TLS and the configured Entra administrator group.
2. Create the application login with `CREATE ROLE flask_web LOGIN;`. Through an authorized secret-management session, retrieve the password component of the vault's `database-url` secret and set it using the interactive `psql` command `\password flask_web`. Do not put the URL or password in scripts, logs, or shell history.
3. Run the application's schema initialization, if any. Grant `flask_web` access only to the schema, tables, and sequences it uses. The app must not run as the server administrator.
4. Confirm database-backed requests succeed at `web_url`. Coordinate future password changes between the SQL login and the vault secret before restarting revisions.

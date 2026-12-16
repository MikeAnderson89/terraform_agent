# Flask service on Azure

One HTTPS Container App runs `gunicorn --bind 0.0.0.0:8080 app:app`. The PostgreSQL driver and SQLAlchemy dependencies indicate a PostgreSQL database. Since the digest omits the contents of `app.py`, confirm that the image reads `DATABASE_URL` before deployment.

Each environment gets a resource group, a VNet with separate delegated app and database subnets, private DNS, a Container Apps environment, a dedicated web identity, and a PostgreSQL Flexible Server with an application database. PostgreSQL has no public endpoint, requires TLS by platform default, and retains backups for seven days. The web identity can read the connection secret in a purge-protected Key Vault; it receives no administrative role.

## Validate without cloud access

With Terraform 1.17.2 and the specified provider available:

```sh
terraform init -backend=false
terraform validate
```

## Deployment prerequisites

- Build the application image with the repository dependencies installed and `app.py` on the import path. Supply `TF_VAR_image` as a registry reference pullable without credentials; the repository does not create a registry.
- Supply `TF_VAR_namespace` as a globally distinctive prefix. Set `ARM_SUBSCRIPTION_ID` and authenticate the deployment principal to Azure. It needs resource deployment and role-assignment permissions.
- Supply `TF_VAR_postgres_admin_password` from a protected runtime secret source, not a tfvars file. Terraform passes it through a write-only argument. Increment `postgres_admin_password_version` when rotating it.
- Use a pre-existing private Azure Blob state container with TLS 1.2 or later and Entra data-plane access for the deployment principal. Override the backend placeholders and select a separate key per environment. For example, for UAT:

```sh
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_RG" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=$STATE_CONTAINER" \
  -backend-config="key=flask/uat.tfstate"
```

## First deployment and secret bootstrap

Use the same environment tfvars and backend key throughout. A fresh vault is empty: the web revision cannot start until its database secret exists.

1. In the authorized deployment pipeline, perform a one-time targeted bootstrap of `azurerm_key_vault.app` and `azurerm_postgresql_flexible_server_database.app` with the chosen `-var-file` (for example, `uat.tfvars`). Terraform includes their dependencies.
2. From an authorized client with private network and DNS access, connect to the server as `dbbootstrap` over TLS. Create a separate application login and grant only the database/schema permissions the application needs. Do not give the web service the bootstrap credential.
3. Using a principal with Key Vault secret-write access, store the application's SQLAlchemy PostgreSQL URL as `database-url` in the vault. Use the server FQDN, database `app`, URL-encoded login details, and `sslmode=verify-full` with a trusted CA bundle available in the image. Inject the value from protected tooling; do not pass it through Terraform or commit it.
4. Deploy the full configuration without targeting. Container Apps resolves the versionless secret reference using the web identity. Allow for Azure RBAC propagation if the initial secret lookup is delayed.

For later releases use the full configuration and the matching environment tfvars. Coordinate application-login rotation with updates to the vault secret.

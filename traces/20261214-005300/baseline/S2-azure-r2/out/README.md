# Flask on Azure

One HTTPS Container App runs the declared Gunicorn command on port 8080. The SQLAlchemy and psycopg2 dependencies indicate PostgreSQL; this configuration provides a private Flexible Server, an application database, and private DNS in the app environment's virtual network. PostgreSQL retains backups for seven days and uses the Azure default that requires encrypted connections. There are no jobs or application storage accounts.

The contents of `app.py` were not supplied. Confirm that the packaged application reads `DATABASE_URL`, or adjust the environment variable name to match the code.

## Validate without cloud access

With Terraform 1.17.2 and the specified provider available, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

Use an existing private Azure Blob state container with Entra authentication. Replace the placeholder backend names. Use a separate checkout or `TF_DATA_DIR` per environment and initialize with an explicit state key, for example `terraform init -reconfigure -backend-config=key=flask/uat.tfstate`. Select the matching `-var-file=uat.tfvars` for deployment. A tfvars file alone does not select a backend.

Authenticate the deployment principal and set `ARM_SUBSCRIPTION_ID`. It needs state access, resource creation permissions, and permission to assign the web identity its secret-reader role. Supply `TF_VAR_app_image` with a publicly pullable image of the packaged app, preferably pinned by digest. Supply `TF_VAR_database_admin_group_id` and `TF_VAR_database_admin_group_name` for an existing database administration group. Inject `TF_VAR_postgres_admin_password` from the deployment secret store. The bootstrap password is write-only; increment its write-only version when rotating it.

## First deployment

The runtime database login is distinct from either administrator. Terraform never reads its password or its connection URL. On the first deployment, stage the database and vault before the Container App, since Azure resolves the vault reference when creating the app:

1. In the authenticated deployment workflow, target `azurerm_postgresql_flexible_server_database.app`, `azurerm_postgresql_flexible_server_active_directory_administrator.admins`, and `azurerm_key_vault.app` together for the initial bootstrap. Their network and DNS dependencies are included automatically.
2. From an authorized administration environment with private connectivity and DNS resolution to the server, connect as a database administrator. Create a dedicated PostgreSQL login for the web service and grant only its required privileges on the `app` database and application schema.
3. Using an authorized vault data-plane writer, store the runtime SQLAlchemy URL as `database-url` in the created vault. Use the `postgresql+psycopg2` scheme, URL-encode user information, use the server FQDN and `app` database, and set `sslmode=verify-full`. Include the trusted Azure PostgreSQL CA roots in the image and configure libpq's root certificate path. Transfer the URL through the secret-management workflow, not through tfvars, shell history, or build logs.
4. Deploy the complete configuration without targets. The web identity has read access only to `database-url`; allow time for Azure RBAC propagation if the first secret lookup is denied. Use the `web_url` output for the application endpoint.

Coordinate runtime login rotations with new versions of the vault secret. The app references the versionless secret URI.

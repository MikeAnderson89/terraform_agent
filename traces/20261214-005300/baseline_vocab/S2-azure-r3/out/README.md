# Flask on Azure

The Gunicorn deployment command identifies one HTTP service on port 8080. The psycopg2 and SQLAlchemy dependencies indicate PostgreSQL. Because the digest does not include the body of `app.py`, the runtime contract assumed here is a PostgreSQL connection string in `DATABASE_URL`; verify that name against the application before deployment.

The service has one public HTTPS endpoint, a dedicated managed identity and read access to one runtime secret in a purge-protected Key Vault. PostgreSQL Flexible Server and its application database are accessible through the VNet and private DNS, not through a public database endpoint. The server keeps seven days of backups and uses PostgreSQL's Azure default of required secure transport. There are no jobs, schedules, separate frontend, telemetry service or other application data services.

## Validate without Azure credentials

```sh
terraform init -backend=false
terraform validate
```

## Deployment prerequisites

1. Publish the application image to a registry from which Container Apps can pull anonymously. Set `TF_VAR_image` to its full image reference, preferably pinned by digest. Gunicorn must be on `PATH` and `app:app` importable from the image working directory.
2. Use an existing protected Azure Blob state container. Replace the backend placeholders or override them during initialization. Authenticate the provider and backend with Azure CLI or workload federation and set `ARM_SUBSCRIPTION_ID`. The deployer needs state blob access, resource management permissions and permission to assign the two vault-scoped roles.
3. Keep state separate per environment. For dev, initialize with `terraform init -reconfigure -backend-config="key=flask/dev.tfstate"` after configuring the backend names. Use the matching `dev.tfvars` in the deployment pipeline. Repeat with corresponding keys and variable files for UAT and production.
4. Inject `TF_VAR_postgres_admin_password` and `TF_VAR_app_db_password` from the pipeline secret manager. Use independent random values. These ephemeral inputs feed write-only provider arguments; the administrator password is not an application secret. Do not put either value in tfvars, shell history or logs.
5. **Bootstrap the application login before starting the service.** For a first deployment, stage database creation through `azurerm_postgresql_flexible_server_database.app` and its dependencies. From a trusted administration path with private connectivity and DNS resolution, connect to `appdb` as `pgbootstrap`, create login `flask_app`, and set its password using a secure interactive password prompt or secret-aware database tooling. Use the same application password injected above. Grant connection and only the schema/table/sequence privileges required by `app.py`. SQL roles and schema setup are database operations, not AzureRM resources. Then deploy the full configuration. Allow for Azure RBAC propagation before vault writes and Container App secret resolution.

For rotation, update the corresponding pipeline secret and increment its version input. Coordinate application login changes with the database password update and Container Apps secret refresh to avoid failed connections. Keep the backend private to authorized operators, including access to historical state.

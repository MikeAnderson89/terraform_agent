# Flask on Azure Container Apps

The Gunicorn deployment command calls for one public HTTPS service on port 8080. `psycopg2` and `schema.sql` indicate PostgreSQL. Each environment gets a dedicated Container App identity, a private PostgreSQL Flexible Server and database, delegated networking and private DNS, and a purge-protected Key Vault with **one runtime secret**: the database connection URI. The identity can read that secret, not administer the vault or database. No recurring task, separate frontend, or telemetry integration is evident in the digest.

## Inputs and validation

1. Build and publish a Linux container image of the application with its dependencies, including `gunicorn` on `PATH` and `app.py` in the working directory. Set `TF_VAR_image` to an anonymously pullable image reference, preferably digest-pinned. No registry is created.
2. Check `app.py` before deployment: its contents were not included. The assumed connection contract is a libpq URI in `DATABASE_URL`. Set `TF_VAR_database_url_env_name` if the application uses a different name.
3. Use Terraform 1.17.2. For offline configuration validation with the provider available locally, run `terraform init -backend=false` followed by `terraform validate`.
4. For deployment, authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Replace the backend placeholders with an existing protected state account and container. Initialize each environment with its own key (for example, `terraform init -reconfigure -backend-config="key=flask/uat.tfstate"`) and select the **matching** `-var-file=uat.tfvars` in the deployment pipeline. The deployment principal needs state blob access, resource creation rights and authority to assign the vault roles.
5. Supply the existing database operator group's display name and object ID via `TF_VAR_database_admin_group_name` and `TF_VAR_database_admin_group_id`. Inject separate high-entropy credentials as `TF_VAR_db_admin_password` and `TF_VAR_app_db_password` from the deployment secret manager, never from a checked-in file. Use an Azure-compliant administrator password. `database_override.tf` enables mixed authentication so the operator group can bootstrap via Entra and the application can connect via native PostgreSQL credentials. Both password-bearing Terraform inputs are ephemeral and flow to write-only provider attributes.

## Database bootstrap

From an existing administration host with private network and DNS access, connect to `appdb` over TLS as a database administrator. Create the non-admin login `app_runtime`, set its password using a secure interactive password prompt to match `TF_VAR_app_db_password`, and install the application repository's `schema.sql` as the schema owner. Grant `app_runtime` only the schema usage, table operations and sequence access required by `app.py`. SQL bootstrap is an operator step: Azure resource provisioning does not execute the schema or create native application roles. Complete it before routing users to the service.

For credential changes, coordinate the SQL login password change with publication of the new vault secret, increase `credential_revision`, and verify the running revision has refreshed its secret before resuming traffic. Role assignments can take time to propagate at initial deployment.

# Flask on Azure

The deployment command identifies one HTTP service: Gunicorn serves `app:app` on port 8080. The psycopg2 and SQLAlchemy dependencies suggest PostgreSQL. The digest does not include the contents of `app.py`, so confirm that it uses PostgreSQL and check its connection variable before deployment. The assumed contract is one secret, a PostgreSQL URL in `DATABASE_URL`; set `database_url_env` if the variable has another name.

Terraform creates one externally accessible HTTPS Container App with a dedicated managed identity, a VNet-integrated Container Apps environment, and a PostgreSQL Flexible Server with an `app` database. The server has private DNS, no public access, encrypted connections and seven days of backups. The identity can read the connection URL from the application's purge-protected Key Vault. The digest gives no evidence of jobs, a separate frontend, end-user authentication, application telemetry or other application services.

## Validate without Azure credentials

With Terraform 1.17.2 and the pinned providers available:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Build a Linux container image with the application as its working directory and `requirements.txt` installed. Set `TF_VAR_image` to an anonymously pullable image reference, preferably pinned by digest. No registry is created.
2. Select `dev.tfvars`, `uat.tfvars` or `prod.tfvars`. Set `TF_VAR_db_admin_group_id` and `TF_VAR_db_admin_group_name` to an existing database operators group's object ID and display name. Authenticate to Azure and supply `ARM_SUBSCRIPTION_ID`. The deployment identity needs resource-management and role-assignment permissions and access to the state container.
3. Use an existing private, access-controlled Azure Blob state container. Replace the backend placeholders or override them during initialization. **Use a different state key for every environment**; the tfvars file does not select the backend. For example, after replacing the backend storage names, initialize UAT with `terraform init -reconfigure -backend-config=key=flask/uat.tfstate` and use `-var-file=uat.tfvars` for deployment operations. Protect state and its backups as secrets: state contains generated passwords and the connection URL.
4. **Bootstrap the SQL login before serving traffic.** AzureRM creates the database but does not manage SQL roles inside it. For initial deployment, provision `azurerm_key_vault_secret.database_url` and `azurerm_postgresql_flexible_server_active_directory_administrator.operators` with their dependencies first. From an authorized client with private network reachability, connect to `app` as the Entra database administrator over TLS. Create the non-admin `web_app` login and set its password to the password component of the vault's `database-url` using a secure interactive password prompt. A database operator performing this step also needs authorized secret retrieval. Grant `CONNECT` on `app`, `USAGE` on the application schema, and only the table, sequence or schema creation privileges required by `app.py`. Do not give the container the server administrator credential.
5. Complete the full environment deployment after SQL initialization. Allow time for Key Vault RBAC assignments to propagate if Azure initially denies secret access. Verify the HTTPS endpoint and a database-backed request. Coordinate subsequent password changes between the SQL login and Key Vault; updating a vault value alone does not change a PostgreSQL role.

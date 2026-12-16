# Flask service on Azure

Each environment has one HTTPS Container App, one PostgreSQL database and one runtime secret: the PostgreSQL connection URI in Key Vault. Gunicorn serves `app:app` on port 8080. The app's dedicated user-assigned identity can read secrets in its application-specific vault. The database is reachable through the VNet and private DNS, not a public firewall exception. Flexible Server requires encrypted connections by default and retains backups for seven days.

The digest includes the deployment command, a PostgreSQL driver and `schema.sql`, but not the contents of `app.py` or the schema. This configuration assumes a single database URI, exposed as `DATABASE_URL`; confirm the name against the application or set `database_url_env`. A schema file alone does not imply a separately deployed job. No worker, schedule, queue, object store, document store, model, standalone frontend, identity provider or application telemetry service is provisioned.

## Validate without credentials

With Terraform 1.17.2 and the specified provider available:

```sh
terraform init -backend=false
terraform validate
```

## Deployment handoff

1. Use a pre-existing private Azure Blob state container. Replace the placeholders in `backend.tf`, authenticate with Microsoft Entra ID, and set `ARM_SUBSCRIPTION_ID`. The deployment principal needs state-container data access, permission to create the listed resources, and permission to assign the two vault-scoped roles. Initialize a separate backend key per environment, for example `terraform init -reconfigure -backend-config="key=dev/app.tfstate"`. Pair that key with `-var-file=dev.tfvars`; use matching pairs for UAT and production.
2. Supply `TF_VAR_namespace` with a prefix that makes the vault and server names globally unique. Set `TF_VAR_app_image` to a published image, preferably pinned by digest. The image must include the application, packages from `requirements.txt`, and the trusted Azure PostgreSQL root CA certificates configured for libpq (for example through `PGSSLROOTCERT`).
3. Inject independent, randomly generated `TF_VAR_admin_password` and `TF_VAR_app_db_password` values through the deployment system's protected environment. The administrator password must meet Azure complexity rules. Neither password belongs in a variable file. Terraform passes ephemeral inputs to write-only provider arguments. Increment the corresponding password version when rotating it.
4. **Bootstrap the database before serving requests.** In the first deployment, provision through `azurerm_key_vault_secret.database_url` first (a targeted bootstrap stage), then complete the full configuration after database setup. From an authorized client with private network routing and DNS, connect to `appdb` as `pgbootstrap` over verified TLS. Apply the application's `schema.sql`. Create a non-administrative login named `webapp`, set its password from the same protected app-password input using a secure password prompt, and grant it connect, schema usage and only the table and sequence privileges the application needs. Database roles and SQL schema are data-plane setup, not Azure resources managed by this repository. Never give the container the bootstrap credential.
5. Finish the normal deployment and check `web_url`. New vault role assignments may need time to propagate before the secret can be written or read. On application-password rotation, coordinate the database role password update with the vault update and Container App secret refresh; the app references the versionless secret URI.

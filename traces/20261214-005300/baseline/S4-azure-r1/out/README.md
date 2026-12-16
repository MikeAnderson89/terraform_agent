# Flask on Azure

Each deployment creates one public HTTPS Container App running Gunicorn on port 8080 and one private PostgreSQL Flexible Server with an `app` database. The app environment and server use separate delegated subnets in one VNet; the linked private DNS zone lets Gunicorn's workers connect by hostname. PostgreSQL retains backups for seven days and uses Azure's default enforced TLS.

The web workload has its own user-assigned identity. Its only Azure role here is read access to secrets in the deployment's Key Vault, which contains the application's connection URI. There is no worker, scheduled job, image registry or application storage account.

## Validate without Azure credentials

With Terraform 1.17.2 and the specified provider available:

```sh
terraform init -backend=false
terraform validate
```

## Configure a deployment

1. Build a Linux container image with `app.py` in the working directory, the packages from `requirements.txt` installed, and `gunicorn` on `PATH`. Publish it to an anonymously readable repository and set `TF_VAR_app_image` to its image reference, preferably pinned by digest.
2. Choose a globally distinctive `TF_VAR_installation`. Select one environment file for deployment (for example, `-var-file=uat.tfvars`). The digest lists but does not include the contents of `app.py`, `README.md` or `schema.sql`. Confirm that the app reads a PostgreSQL URI from `DATABASE_URL`; if it uses another variable for the URI, set `TF_VAR_database_env_name`.
3. Use an existing private Azure Blob state container. Supply its actual resource group, account, container and an environment-specific key at backend initialization. Authenticate using Azure CLI or workload federation and configure the target subscription via `ARM_SUBSCRIPTION_ID`. For example, with the `STATE_*` shell variables set to your backend names, initialize UAT with:

   ```sh
   terraform init -reconfigure \
     -backend-config="resource_group_name=$STATE_RG" \
     -backend-config="storage_account_name=$STATE_ACCOUNT" \
     -backend-config="container_name=$STATE_CONTAINER" \
     -backend-config="key=flask/uat.tfstate"
   ```

   Keep each environment's backend key paired with its matching tfvars file. The deployment identity needs backend blob access, resource creation and role-assignment permissions, and Key Vault data-plane permission to manage the connection secret (for example, inherited Key Vault Secrets Officer). These operator privileges are not granted to the web identity.
4. Inject `TF_VAR_database_admin_password` and `TF_VAR_database_url` from the deployment secret store. The first is for `dbbootstrap`; the second must use a **different**, application-only PostgreSQL login. For Azure public cloud the server host is `<installation>-<environment>-pg.postgres.database.azure.com`, port `5432`, database `app`. URI-encode credentials and use `sslmode=verify-full` with the Azure PostgreSQL CA chain trusted by libpq in the image. Both Terraform inputs are ephemeral and flow to write-only provider attributes. Increment the corresponding version input when rotating either value.
5. As part of the database release, use an authorized client with private network and DNS access to initialize the database from the application's `schema.sql`, create the application login matching the stored URI, and grant only the SQL privileges the service requires. Azure RBAC on the vault does not grant SQL access. Complete this step before directing users to `app_url`; SQL provisioning is not performed by Terraform.

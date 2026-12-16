# Flask service on Azure

The deployment command identifies one HTTP workload: Gunicorn serves `app:app` on port 8080. The PostgreSQL driver and SQLAlchemy indicate a relational database. Since the digest omits the contents of `app.py`, this repository assumes the service reads **one runtime secret**, a PostgreSQL connection URL in `DATABASE_URL`. Confirm that variable name against the application before deployment.

The public HTTPS Container App uses a dedicated user-assigned identity to read the connection URL from a purge-protected Key Vault. The app environment and PostgreSQL Flexible Server occupy separate delegated subnets; private DNS provides database name resolution. PostgreSQL has no public access, requires TLS by default and retains backups for seven days. The application does not receive an administrator credential. No job, scheduler, frontend host, telemetry workspace, queue, object store, key-value store, end-user identity provider or model deployment is included.

## Validate without cloud access

With Terraform 1.17.2 and the specified AzureRM provider available:

```sh
terraform init -backend=false
terraform validate
```

## Deployment inputs and setup

1. Publish an image that can be pulled without registry credentials. Include the application and `requirements.txt` dependencies, with the working directory set so `app:app` is importable. Set `TF_VAR_image` to the image reference, preferably pinned by digest.
2. Use an existing private Azure Blob state container. Replace the backend placeholders and initialize with a distinct key for each environment, for example `terraform init -reconfigure -backend-config=key=flask/uat.tfstate`. Always pair that key with the matching `-var-file=uat.tfvars` (likewise for dev and prod).
3. Authenticate the deployment identity and set `ARM_SUBSCRIPTION_ID`. It needs backend blob access, resource creation permissions and permission to create the vault-scoped role assignments. Supply `TF_VAR_database_admin_group_id` and `TF_VAR_database_admin_group_name` for an existing Entra operations group. This is database administration, not application user sign-in.
4. From a protected deployment secret manager, inject independent `TF_VAR_bootstrap_password` and `TF_VAR_database_password` values satisfying PostgreSQL password requirements. Do not enter them in tfvars or shell history. Both inputs are ephemeral and their Terraform destinations are write-only. Only the restricted application login belongs in the runtime URL.
5. **Database bootstrap is required before serving traffic.** AzureRM creates the database but cannot create SQL login roles. For initial rollout, stage the database, Entra administrator and vault secret before releasing the web revision. From a private network path with DNS resolution, connect as a database administrator over TLS, create the `flask_app` login and set its password from the same protected `database_password` input (for example with `psql`'s interactive `\password flask_app`). Grant it `CONNECT` on `app` and only the schema and object privileges needed by the application. Initialize any application schema required by the actual source. Then complete the full infrastructure deployment.
6. On application credential rotation, coordinate the SQL password change with a new vault secret version by increasing `credential_revision`. Verify the web revision has refreshed the secret and can open a new database connection. For independent bootstrap administrator rotation, increase `bootstrap_revision`.

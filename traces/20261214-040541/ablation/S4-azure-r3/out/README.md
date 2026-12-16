# Azure guestbook

One HTTPS Container App serves Flask on port 8080. Its dedicated managed identity reads two Key Vault secrets: `SESSION_SECRET` and `DATABASE_URL`. PostgreSQL Flexible Server has private VNet connectivity, private DNS, mandatory TLS and seven-day backups. The app uses the `guestbook` database, not the administrator account.

## Deploy

1. Use Terraform 1.17 and authenticate AzureRM (including `ARM_SUBSCRIPTION_ID`). Provide access to deploy the resources and assign the vault reader role. The deployer needs inherited Key Vault Secrets Officer access to manage secret values. Configure an existing private Azure Blob state container with Entra data-plane access.
2. From a separate working directory per environment, initialize with `terraform init -backend-config=storage_account_name=YOURACCOUNT -backend-config=key=dev/guestbook.tfstate`. Override the state resource group/container if needed. Match the state key to the chosen environment.
3. Set `TF_VAR_prefix` to a globally distinctive prefix and `TF_VAR_image` to a pullable, prebuilt guestbook image requiring no registry credentials. Include the system CA bundle at `/etc/ssl/certs/ca-certificates.crt`. Inject `TF_VAR_admin_password`, `TF_VAR_guestbook_password` and `TF_VAR_session_secret` from a secure runner secret store on every run. Use strong independent values. Secret inputs are ephemeral and the provider receives them via write-only arguments.
4. Review and deploy with the matching file (e.g. `terraform plan -var-file=dev.tfvars` then `terraform apply -var-file=dev.tfvars`). Allow time for Azure RBAC propagation; retry if the initial Key Vault reference resolution fails.
5. From a trusted client with private connectivity and DNS, connect as `dbadmin` to `guestbook` over verified TLS. Create login role `guestbook` using the supplied guestbook password via a secure password prompt. Execute the application's `schema.sql` as migration administrator and grant the app role CONNECT on the database, USAGE on schema public, SELECT and INSERT on entries, and USAGE on its ID sequence. Complete this before serving traffic. Check `/healthz` for HTTP readiness and `/entries` for database access.

For rotation, update the injected values and increment `credential_version`. Coordinate the guestbook role password change with the secret update and app refresh. Never pass secrets in checked-in tfvars or on the command line.

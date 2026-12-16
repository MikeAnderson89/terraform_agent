# Azure guestbook

One HTTPS Container App serves Flask on port 8080. Its dedicated user-assigned identity can read the two secrets in the application Key Vault: `SESSION_SECRET` and `DATABASE_URL`. The Container Apps environment and PostgreSQL Flexible Server use separate delegated subnets; linked private DNS resolves the server without public database access. PostgreSQL retains backups for seven days. The vault uses purge protection.

## Deployment

1. Publish a pullable guestbook image that installs `requirements.txt` and starts `app.py`. Configure Azure credentials and `ARM_SUBSCRIPTION_ID`. Use a stable deployment principal with rights to manage the listed resources and blob data access to an existing private Azure state container.
2. Replace the backend placeholders. Initialize with `terraform init -reconfigure -backend-config="key=guestbook/dev.tfstate"`. Match the key to the selected environment every time. Use separate state per environment.
3. Set `TF_VAR_prefix` (globally distinctive) and `TF_VAR_image`. Inject `TF_VAR_admin_password`, `TF_VAR_app_password` and `TF_VAR_session_secret` from a secure credential source. Use strong, stable values, never files or CLI literals. Inputs are ephemeral; password and vault writes use write-only arguments. Increment `credential_revision` when rotating and coordinate changes with the SQL login below.
4. Run `terraform validate`; in a credentialed deployment use the matching `-var-file=dev.tfvars`, `uat.tfvars` or `prod.tfvars` for your deployment workflow.
5. Before serving traffic to `/entries`, connect from a network with private routing and DNS to `postgres_host` as `gbadmin` using TLS. In `guestbook`, run `/repo/schema.sql`, create the non-admin login `guestbook_app` with the password supplied as `app_password` (use a secure prompt), and grant CONNECT on the database, USAGE on schema public, SELECT and INSERT on public.entries, and USAGE on public.entries_id_seq. These SQL data-plane steps are not performed by Terraform. Test `/healthz` and then `/entries` at `app_url`; only the latter exercises the database.

# Flask API on Google Cloud

The Gunicorn deployment command identifies one HTTP service on port 8080. The PostgreSQL driver and `schema.sql` indicate a relational database. This repository creates a Cloud Run service with its own service account, a Cloud SQL for PostgreSQL instance and application database/login, and **one runtime secret** containing the database URI. The digest does not show `app.py`; confirm that it reads a PostgreSQL URI and set `database_url_env` to the name it expects (default `DATABASE_URL`).

Cloud Run reaches PostgreSQL over Direct VPC egress, a dedicated subnet and a private services connection. The database has no public IP, requires encrypted connections, has automated backups and is deletion-protected. The runtime account can read only the application's secret through the grant created here. The HTTPS endpoint accepts external ingress but requires an IAM-authorized caller; the repository grants no public invocation rights.

There is no evidence of a separately deployed frontend, batch process, scheduler or additional managed application service. A schema file alone is not a migration workload.

## Use

1. Use a separate billing-enabled project per environment. Enable Service Usage, configure Application Default Credentials for the deployment identity, and ensure it can enable the listed APIs, manage these resources and attach the runtime account.
2. Build and publish the application image separately. Include `app.py`, install `requirements.txt`, and use a working directory where Gunicorn can import `app:app`. Replace the project and image placeholders in the chosen tfvars file. Prefer an immutable image digest for releases. The Cloud Run service agent must be able to pull it.
3. Supply a pre-existing private GCS state bucket with restricted IAM, uniform bucket-level access, public access prevention and versioning. Initialize with a distinct backend prefix per environment. For example, for development:
   ```sh
   terraform init -reconfigure \
     -backend-config="bucket=${TF_STATE_BUCKET}" \
     -backend-config="prefix=flask-postgres/dev"
   terraform validate
   ```
   For offline configuration validation in a fresh directory, use `terraform init -backend=false` with the provider available locally, then `terraform validate`.
4. Configure the deployment system to inject `TF_VAR_db_password` from its credential store, not from a file in this repository. Supply the **same** generated value for each deployment until rotation. Terraform passes it to write-only Cloud SQL and Secret Manager fields without storing the password or credential-bearing URI in state. For rotation, change the injected value and increment `credential_revision` together. Coordinate a rollout: old instances can lose database access once the password changes.
5. Use the matching environment tfvars file with the initialized backend in the authorized deployment pipeline. Before sending application traffic, initialize the database using the application's `schema.sql` from an authorized private-network administration path and ensure the application login has the required schema privileges. Grant `roles/run.invoker` on the service only to intended callers and use an identity token with the service URI as audience.

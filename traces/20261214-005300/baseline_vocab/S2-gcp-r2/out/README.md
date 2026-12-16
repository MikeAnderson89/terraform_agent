# Flask service on Google Cloud

The Gunicorn deployment command calls for one long-running Cloud Run service on port 8080. The combination of SQLAlchemy and psycopg2 indicates PostgreSQL. This configuration creates one Cloud SQL instance, application database and login, and **one runtime secret**: the database connection URL. The digest does not include the body of `app.py`; confirm that the application reads `DATABASE_URL`, or set `db_url_env_name` to the name it expects.

Cloud Run connects directly to the database's private IP using a regional subnet and private services access. The database requires encrypted connections, has automated backups and point-in-time recovery, and is protected against deletion in both Terraform and Cloud SQL. The service's dedicated identity can read the connection secret without a service account key. The HTTPS endpoint accepts external traffic but requires Cloud Run IAM authentication; the repository grants no public invocation rights.

## Setup

1. Use a separate billed project for each environment. Enable the Compute Engine, Service Networking, Cloud SQL Admin, Secret Manager, IAM and Cloud Run APIs. Use a deployment identity authorized to create the listed resources, configure private services access, and act as the runtime service account.
2. Publish the application image to a registry accessible to Cloud Run. It must contain `app.py`, Gunicorn and the dependencies from `requirements.txt`. Replace the project and image placeholders in the chosen `.tfvars` file.
3. Supply an existing private GCS state bucket. Enable uniform bucket-level access, public access prevention and versioning, and restrict state access: the generated database password and secret version payload are sensitive and are stored in Terraform state. Never export state into source control.
4. Initialize with a distinct backend prefix per environment. For example, with `STATE_BUCKET` set to the dev state bucket name:

   ```sh
   terraform init -reconfigure \
     -backend-config="bucket=$STATE_BUCKET" \
     -backend-config="prefix=flask-postgres/dev"
   terraform validate
   ```

   Select `dev.tfvars` with `-var-file=dev.tfvars` in the authorized deployment workflow. For UAT and production, change both the backend location and variable file. A variable file alone does not isolate state. For local schema validation without backend credentials, use `terraform init -backend=false` in a fresh checkout followed by `terraform validate`.

5. Grant `roles/run.invoker` on the deployed service only to intended callers. Use an identity token with the service URL as its audience when testing the endpoint.

The supplied subnet and private services ranges must not overlap any connected networks. No jobs, schedules, separately served frontend, or additional application services are indicated by the digest.

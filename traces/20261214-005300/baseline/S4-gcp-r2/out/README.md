# Flask on Cloud Run with private PostgreSQL

Each environment gets one Cloud Run service. It runs `gunicorn --bind 0.0.0.0:8080 app:app` under a dedicated service account. The HTTPS endpoint accepts external traffic but requires an authenticated caller with `run.routes.invoke`; this repository grants no public invocation rights.

The PostgreSQL dependency and `schema.sql` indicate a relational database. Cloud SQL has a private IP, requires encrypted connections, takes automated backups and has deletion protection enabled in both Terraform and Cloud SQL. Cloud Run reaches it through Direct VPC egress, a regional subnet and a private services access connection. The service account can read the connection URI from one Secret Manager secret; direct PostgreSQL connections authenticate with a generated database password.

## Application contract

The digest lists `app.py`, the application README and `schema.sql` without their contents. Confirm that the application accepts a PostgreSQL URI before deployment. The default variable name is `DATABASE_URL`; set `database_url_env` if the application expects another name. Terraform creates the database, not its tables. If the application does not initialize them, have a database administrator run the application's `schema.sql` over an encrypted private connection and grant the runtime user the necessary table and sequence privileges.

## Setup and validation

1. Use Terraform 1.17.2. Set the project and image in the chosen environment file. Supply an existing container image containing `app.py`, Gunicorn and the dependencies from `requirements.txt`. Use an immutable image digest for a deployment.
2. For static validation without cloud credentials, run `terraform init -backend=false` and `terraform validate` with the specified providers available.
3. For cloud use, provide Application Default Credentials, a billing-enabled project and an existing private GCS state bucket. Enable Compute Engine, Service Networking, Cloud SQL Admin, Cloud Run, IAM and Secret Manager APIs. Ensure the Cloud Run service agent can pull the image and use Direct VPC egress. The deployment identity needs permissions to manage the declared resources, attach the runtime identity and access the state bucket.
4. Initialize the remote backend with a separate bucket or prefix per environment. For example, for dev use `terraform init -reconfigure -backend-config="bucket=YOUR_PRIVATE_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"` and select `-var-file=dev.tfvars` in the deployment workflow. Changing the variable file alone does not switch state.
5. Restrict access to state and its historical versions: state contains the generated credential and connection URI. Do not export them into source control or CI logs. For a request to the endpoint, use an authorized caller's Google-signed ID token with the service URL as audience.

# Flask on Cloud Run with private PostgreSQL

The deployment command identifies one HTTP workload: Gunicorn serving `app:app` on port 8080. The psycopg2 dependency and `schema.sql` indicate PostgreSQL. The source of `app.py` was not included in the digest, so the runtime contract assumes one credential-bearing PostgreSQL URI in `DATABASE_URL`. Check that contract before deployment; set `database_url_env` if the code uses another name.

Terraform creates one Cloud Run service with its own keyless identity, one Cloud SQL instance with an application database and login, and one Secret Manager secret containing the connection URI. Only the web identity receives a runtime grant on that secret. Direct VPC egress and private services access connect the service to the database without a public SQL address. PostgreSQL requires encrypted connections and has automated backups and deletion protection. Cloud Run accepts HTTPS requests but retains its invoker IAM check; no public invoker grant is created.

There is no separate worker, schedule, frontend or telemetry integration indicated. The schema file is a database setup input, not evidence of a recurring workload.

## Setup

1. Use Terraform 1.17.2. For syntax and provider validation without backend credentials, run `terraform init -backend=false` followed by `terraform validate`.
2. For deployment, use a separate billed project per environment. Enable the Compute Engine, Cloud Run, IAM, Cloud SQL Admin, Service Networking and Secret Manager APIs. Enable Artifact Registry if using the example image layout. Use a deployment identity authorized to manage these resources and attach the runtime service account.
3. Build and publish the application image in an existing registry readable by Cloud Run. Replace the example project and image in each environment file; prefer an immutable image digest.
4. Bootstrap a restricted GCS state bucket separately with uniform bucket-level access, public access prevention and versioning. Authenticate with Application Default Credentials. For dev, initialize with `terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"`. Use the matching environment prefix and tfvars file for UAT and production. Tfvars do **not** select the backend.
5. Have the deployment system inject `TF_VAR_database_password` from a secure credential source. Use a high-entropy value meeting the variable constraints, keep it consistent across runs, and never pass it in a checked-in file or command-line argument. Terraform passes it through ephemeral input and write-only provider fields, not outputs or persisted state. Select the matching `-var-file=dev.tfvars`, `-var-file=uat.tfvars` or `-var-file=prod.tfvars` in the deployment workflow.
6. Initialize the database using the application's `schema.sql` via an authorized administration path with private connectivity. Review database privileges and grant the application login only the rights needed on the schema. Before routing traffic, verify schema readiness and database access.
7. Authorize intended callers with service-scoped `roles/run.invoker` and invoke the HTTPS endpoint with a Google-signed ID token for that audience.

To rotate credentials, change the secure input and increment `credential_revision` together. Coordinate rollout: existing revisions use the old credential until replaced, and changing a single login's password can interrupt reconnections. Database deletion is deliberately blocked at both the Terraform and Cloud SQL layers.

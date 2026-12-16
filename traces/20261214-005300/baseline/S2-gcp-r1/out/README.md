# Flask on Cloud Run with private PostgreSQL

The deployment command identifies one HTTP workload: Gunicorn serves `app:app` on port 8080. The SQLAlchemy and psycopg2 dependencies indicate PostgreSQL. The digest does not show `app.py`; this configuration assumes it reads a SQLAlchemy-compatible `DATABASE_URL`. Confirm that contract against the application before deployment.

Cloud Run uses a dedicated, keyless runtime service account. Its HTTPS endpoint accepts external traffic but requires authenticated callers with invocation permission. Direct VPC egress connects the service to Cloud SQL through a dedicated subnet and a private services access connection. The PostgreSQL instance has no public IP, rejects unencrypted connections, enables automated backups and has deletion protection at both the Terraform and Cloud SQL layers.

Terraform creates the application database and login. The runtime identity can read the connection URL from one Secret Manager secret; the Cloud Run revision references a specific version. No schema migrations or additional workloads are inferred.

## Setup

1. Use Terraform 1.17.2. For a credential-free syntax and provider-schema check, run `terraform init -backend=false` followed by `terraform validate`.
2. For deployment, use a separate existing project per environment. Enable the Compute Engine, IAM, Service Networking, Cloud SQL Admin, Secret Manager and Cloud Run APIs. Supply an existing image that Cloud Run can pull, with the application and `requirements.txt` dependencies installed.
3. Replace the project and image placeholders in the selected environment file. Prefer an immutable image digest. Check that the subnet and peering ranges in `network.tf` do not overlap any connected networks.
4. Authenticate the deployment identity using Application Default Credentials. It needs access to manage the indicated resources, attach the runtime service account and use the remote state backend. Configure a pre-existing, access-restricted GCS state bucket with uniform bucket-level access and public access prevention. Isolate each environment by backend prefix; for example, initialize dev with `terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-postgres/dev"`. Use a separate working directory or reinitialize with the matching prefix when switching environments.
5. Have your credential store inject a stable, randomly generated password as `TF_VAR_db_password` in the deployment process environment. Do not place it in a file or on the command line. The variable is ephemeral and feeds write-only provider arguments for the SQL login and secret payload. Select the corresponding `-var-file=dev.tfvars`, `-var-file=uat.tfvars` or `-var-file=prod.tfvars` in the deployment workflow.
6. Grant only the intended callers Cloud Run Invoker access. For password rotation, coordinate the new password with an increment of `credential_revision` and deploy both together. Old revisions still reference the previous credential, so allow for reconnections during rollout.

# Notes API on Google Cloud

The digest identifies a long-running Node/Express API and a Replit key-value client. This repository provides one Cloud Run service and one named Firestore Native database for note documents. The service runs as a dedicated service account with database-scoped read/write access. It uses Google-managed runtime credentials, so there are no application secrets or service account keys to distribute. The HTTPS endpoint accepts external traffic but requires IAM-authorized invocation.

## Application image contract

Firestore is not a drop-in endpoint for `@replit/database`. Before deployment, adapt the application's storage calls to the Firestore server SDK, preserving its key and value semantics. For Node.js with `@google-cloud/firestore`, construct the client with `projectId: process.env.GOOGLE_CLOUD_PROJECT` and `databaseId: process.env.FIRESTORE_DATABASE_ID`; omitting the database ID selects the wrong database. Use Application Default Credentials. Terraform does not migrate existing Replit data.

Publish the adapted image to a registry accessible to Cloud Run. Its entrypoint must start the API and listen on `0.0.0.0` at the injected `PORT` (8080). Provide the resulting immutable image reference using `TF_VAR_image`. The original Replit image without the storage change does not meet this contract.

## Setup and validation

1. Replace the sample project IDs with separate billing-enabled environment projects. Enable the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs. Use a region supported by both workloads; choose the database location before creation because it cannot be changed in place.
2. Supply credentials through Application Default Credentials in the deployment environment. The deployer needs permission to manage the declared resources and IAM grant, act as the runtime account, and access the remote state.
3. Use a pre-existing private GCS state bucket with uniform bucket-level access, public access prevention and restricted state access. It is backend infrastructure, not an application storage bucket.
4. For configuration-only validation in a clean checkout, run `terraform init -backend=false` followed by `terraform validate`. No application image or cloud credentials are needed for this check.
5. For a credentialed deployment workflow, initialize an environment-specific backend, for example `terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=notes-api/dev"`. Set `TF_VAR_image` and use `-var-file=dev.tfvars` for that deployment. Pair each UAT or production variable file with its own backend prefix; changing variable files alone does not isolate state.
6. To call the API, use an identity granted `roles/run.invoker` on the service and send its Google-signed ID token with the service URI as audience. This repository does not grant access to anonymous callers.

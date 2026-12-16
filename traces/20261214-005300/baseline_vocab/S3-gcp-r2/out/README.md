# Notes API on Google Cloud

The Node entry point and Express dependency indicate one HTTP service; `@replit/database` indicates a key-value store. This repository creates one Cloud Run service and one Firestore Native database named `notes`. It enables the required service APIs and grants the service's dedicated runtime identity read/write access scoped to that database. Firestore uses the runtime identity, so the application needs **zero stored credentials**. No jobs, schedules, or separate frontend are indicated.

## Container contract

Firestore is not wire-compatible with Replit Database. Before deployment, replace the Replit client in the application image with a Firestore adapter. For example, use `@google-cloud/firestore` with `new Firestore({ databaseId: process.env.FIRESTORE_DATABASE_ID })` and store each note in a document keyed by its note ID. Use Application Default Credentials; do not package a service account key. The HTTP server must listen on `0.0.0.0` at `process.env.PORT` (configured as 8080). Publish the image to a repository readable by Cloud Run. Terraform does not build or modify the application.

## Use

1. Use a separate billing-enabled project and a separate, pre-existing private GCS state bucket per environment. Enable the Service Usage API in each project. Restrict state bucket access to Terraform operators and enable uniform bucket-level access, public access prevention, and versioning.
2. Replace the project and image examples in the chosen `.tfvars` file. Prefer an immutable image digest. The region must support both Cloud Run and Firestore.
3. For a credential-free configuration check in a clean checkout, run `terraform init -backend=false` and `terraform validate`.
4. For deployment, authenticate Terraform using Application Default Credentials with permissions to manage the declared resources, attach the runtime identity, and access the environment's state bucket. In a checkout dedicated to that environment, initialize the remote backend, for example `terraform init -reconfigure -backend-config="bucket=YOUR_DEV_STATE_BUCKET"`. Select `-var-file=dev.tfvars` in the deployment workflow. Pair UAT and production with their own bucket and matching variables file; changing variables alone does not switch state.

The endpoint accepts external traffic but requires Cloud Run IAM authentication. Grant `roles/run.invoker` on the service only to intended callers through your access-management process. Callers send a Google-signed ID token with the service URI as its audience.

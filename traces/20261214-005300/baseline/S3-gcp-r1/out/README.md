# Notes API on Google Cloud

One Cloud Run service runs the Express API. Its dedicated, keyless service account can read and write documents in one named Firestore database. The service accepts external HTTPS requests, but Cloud Run checks caller IAM permissions; the configuration grants no anonymous access.

## Application prerequisite

The package manifest lists `@replit/database`, so this configuration treats the notes store as persistent key/value data, not relational data. Firestore is the Google Cloud replacement, **not** a drop-in endpoint for the Replit client. The digest does not include the body of `index.js`; verify the storage operations before deployment.

Publish an image that starts the API with `npm start`, listens on `0.0.0.0` at Cloud Run's injected `PORT`, and uses a Firestore server client with Application Default Credentials. Configure the client to select the named database from `FIRESTORE_DATABASE_ID` rather than its default database. The application can store each note as a document keyed by its note ID. Existing Replit data is not migrated by Terraform.

## Setup and use

1. Use a separate Google Cloud project per environment. Enable the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs. Publish the image to an existing supported registry accessible to Cloud Run.
2. Update the corresponding `.tfvars` with the actual project, supported region and published image reference (prefer an immutable digest). The image references supplied here are placeholders.
3. For offline configuration validation with the specified provider available locally, use `terraform init -backend=false` followed by `terraform validate`. No Google Cloud credentials are needed for this check.
4. For a deployment, configure Application Default Credentials and use an existing private GCS state bucket. The deployment identity needs bucket access, permission to manage the listed resources and project IAM binding, and permission to act as the runtime account. Initialize with a distinct state prefix for each environment; for example, for dev:
   ```
   terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=notes-api/dev"
   ```
   Use `dev.tfvars` as the `-var-file` in the credentialed deployment workflow. For UAT or prod, change **both** the backend prefix and the variable file before deployment; a variable file alone does not select a different state.
5. Invoke `api_uri` using a caller with Cloud Run Invoker permission and an identity token whose audience is the service URI.

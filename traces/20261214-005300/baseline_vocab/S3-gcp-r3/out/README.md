# Notes API on Google Cloud

The Node entry point and Express dependency indicate one long-running HTTP service. The `@replit/database` dependency indicates a key-value store. This repository creates a Cloud Run service and a Firestore Native database, with one dedicated runtime service account authorized to read and write documents in that database. It enables the APIs needed for those resources. The service has an externally routable endpoint, but no anonymous invocation grant.

## Application prerequisite

**Firestore is not compatible with the Replit Database client.** Before deployment, publish a version of the image that implements the notes store with a Firestore client, for example by mapping each note key to a document in a `notes` collection. The client should use the default database in `GOOGLE_CLOUD_PROJECT` and Application Default Credentials from the runtime identity. No stored credential, service account key, or Replit database URL is needed. The image must listen on `0.0.0.0` at the port in `PORT` (configured as 8080).

The digest lists `index.js` but does not include its contents. Verify the storage operations and port handling against that file when adapting the image. This configuration neither changes the application code nor migrates existing notes.

## Setup and validation

1. Use a separate billing-enabled Google Cloud project for each environment, with the Service Usage API enabled. Use a project without an existing default Firestore database, or import the intended database into `google_firestore_database.notes` before managing it here.
2. Replace the sample project ID and image reference in the selected environment's `.tfvars` file. Supply an image accessible to Cloud Run, preferably by immutable digest. Image repositories and builds are external to this configuration.
3. For offline schema validation with the provider available locally, use `terraform init -backend=false` followed by `terraform validate`. No environment credentials or variable values are needed for validation.
4. For deployment, authenticate Terraform using Application Default Credentials. Use an existing access-controlled GCS state bucket with uniform bucket-level access, public access prevention, and versioning. Initialize with a distinct state prefix for each environment, for example:
   ```
   terraform init -reconfigure \
     -backend-config="bucket=YOUR_STATE_BUCKET" \
     -backend-config="prefix=notes-api/dev"
   ```
   Pair that backend with `-var-file=dev.tfvars` in the deployment workflow. Use matching prefixes and variable files for UAT and production; changing the variable file alone does not isolate state.
5. Grant intended callers `roles/run.invoker` on the service through your access-management process. Call `api_uri` with a Google-signed identity token whose audience is the service URI.

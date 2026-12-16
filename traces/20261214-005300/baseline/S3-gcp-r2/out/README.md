# Notes API on Google Cloud

This configuration maps the Express HTTP process to one Cloud Run service and the notes key/value store to a Firestore Native database. The service has an external HTTPS endpoint, but Cloud Run still checks caller IAM permissions. Its dedicated runtime service account gets data access only for the selected database.

## Application prerequisite

The digest lists `@replit/database`, not a Firestore client. Firestore is a replacement for that store, **not a compatible endpoint for the existing client**. Before deployment, adapt the application's persistence layer to read and write notes in the default Firestore database using Application Default Credentials. No database password or service account key is needed. Migrate any existing notes separately; creating the database does not copy them.

Publish the adapted Node application as a container that starts `node index.js` and listens on `0.0.0.0` at the port supplied by Cloud Run in `PORT`. The repository deploys that image; it does not build it.

## Setup and validation

1. Use a separate billing-enabled project for each environment. Enable the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs. Choose a region available to both services. Use a project without a default database, or import its compatible existing database into `google_firestore_database.notes` before deployment.
2. Replace the example project and image references in the corresponding tfvars file. Use an immutable image digest for releases. Ensure the image is readable by the project's Cloud Run service agent.
3. Use Terraform 1.17.2. For a configuration-only check without cloud credentials, run `terraform init -backend=false` followed by `terraform validate`.
4. For deployment, authenticate Terraform using Application Default Credentials. Use an existing private GCS state bucket with uniform bucket-level access and public access prevention. Initialize a separate state prefix for each environment; for example, for dev:

   ```sh
   terraform init -reconfigure \
     -backend-config="bucket=YOUR_STATE_BUCKET" \
     -backend-config="prefix=notes-api/dev"
   ```

   Use `dev.tfvars` with that state in your deployment workflow. Repeat with matching prefixes and variable files for UAT and production. Selecting a tfvars file alone does not select a different state.

After deployment, `terraform output -raw api_url` returns the endpoint. Authorized clients should send a Google-signed ID token with that URL as the audience. Grant invocation permission to specific callers through your IAM process; this configuration grants no anonymous access.

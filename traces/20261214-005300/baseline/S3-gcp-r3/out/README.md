# Notes API on Google Cloud

The Express HTTP process runs as a single Cloud Run service. Firestore Native mode provides durable key/value storage for notes. The service uses a dedicated, keyless service account with data access limited to the notes database. The HTTPS endpoint accepts external traffic, but Cloud Run requires authenticated callers with invocation permission. This repository grants no public access.

## Application prerequisite

Firestore is a replacement for Replit Database, **not** a compatible endpoint for `@replit/database`. Before deployment, adapt the application's storage calls to the Firestore client, for example by mapping each note key to a document in a `notes` collection. Use the default database and Application Default Credentials; the runtime identity supplies credentials without a password or key file. Existing Replit data is not migrated by Terraform.

Package the adapted application in a container that starts the Node process and listens on `0.0.0.0` at the `PORT` supplied by Cloud Run. Publish the image to a registry readable by Cloud Run.

## Validate without cloud credentials

With Terraform 1.17.2 and the specified provider available, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Use a separate billing-enabled project for each environment, with the Service Usage API enabled. The configuration enables the IAM, Cloud Run and Firestore APIs. Use a project without an existing default Firestore database, or import the matching database before managing it here.
2. Update the corresponding `.tfvars` file with the actual project, supported region and published image reference. Prefer an immutable image digest for releases.
3. Supply an existing private GCS state bucket with uniform bucket-level access and public access prevention. Authenticate the deployment identity using Application Default Credentials. It needs state access and permissions to enable the APIs, manage the declared resources and attach the runtime service account.
4. Initialize a distinct state prefix for the chosen environment. For example, for development:

   ```sh
   terraform init -reconfigure \
     -backend-config="bucket=YOUR_STATE_BUCKET" \
     -backend-config="prefix=notes-api/dev"
   ```

   Use `dev.tfvars` as the variable file in the development deployment workflow. For UAT or production, change **both** the backend prefix and the variable file. A variable file alone does not isolate state.
5. To call the service, use the `api_url` output as the audience for a Google-signed ID token and send it as a bearer token. Authorize only the intended callers with Cloud Run Invoker access.

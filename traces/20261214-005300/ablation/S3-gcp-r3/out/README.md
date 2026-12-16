# Notes API infrastructure

Each environment gets one internal Cloud Run service, one dedicated runtime service account and one deletion-protected Firestore Native default database in its own project. No IAM grants or keys are created.

Before deployment:

1. Choose a project without an existing default database for each environment and enable the Cloud Run, Firestore and IAM APIs. Authenticate Terraform using Application Default Credentials.
2. The original API uses Replit's key-value store. Adapt its storage calls to Firestore using the runtime identity and `FIRESTORE_DATABASE_ID`, then publish an image that listens on `$PORT`. Replace the example project and image in each tfvars file; use immutable image digests for releases.
3. Supply database read/write access for the runtime account through separately managed IAM (for example, `roles/datastore.user` scoped to the notes database). Authorized callers need Cloud Run invoker access and an internal ingress path.
4. Initialize against an existing private, versioned GCS state bucket with a separate prefix per environment. Use a separate working copy per environment to avoid mixing state. For dev, in a configured deployment environment:

   ```sh
   terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=notes-api/dev"
   terraform validate
   terraform plan -var-file=dev.tfvars -out=dev.tfplan
   terraform apply dev.tfplan
   ```

For UAT or production, change both the backend prefix and the variables file to match. Review the plan before applying.

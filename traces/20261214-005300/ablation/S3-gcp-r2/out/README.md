# Notes API on Google Cloud

Each environment uses a separate project containing an internal Cloud Run service (`notes-api`), its dedicated keyless service account (`notes-runtime`), and a regional Firestore Native database (`notes`). Terraform does not grant IAM roles or create a state bucket.

1. Prepare a project with billing and the Cloud Run, IAM and Firestore APIs enabled. Authenticate Terraform with Application Default Credentials. The deployment identity needs permission to manage the three resources and act as the runtime account.
2. The source currently uses Replit Database. Before deploying, adapt its storage calls to use Firestore with default credentials and the database named by `FIRESTORE_DATABASE_ID`. Publish a Cloud Run-compatible image listening on `PORT` and make it readable by the Cloud Run service agent. Replace the example project and image in the selected tfvars file.
3. Use a pre-existing private, versioned GCS state bucket. From a separate working copy per environment, initialize with an environment-specific prefix. For example, for dev:

   ```sh
   terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=notes-api/dev"
   terraform validate
   ```

   Use `-var-file=dev.tfvars` for deployment through your normal Terraform release process. For UAT or production, change both the prefix and the variable file; tfvars alone do not isolate state.
4. Manage runtime access separately: authorize the runtime account for document reads and writes (e.g. `roles/datastore.user` conditioned on the notes database). Grant trusted callers `roles/run.invoker` on the service. Requests require an authenticated caller and a supported internal ingress path.

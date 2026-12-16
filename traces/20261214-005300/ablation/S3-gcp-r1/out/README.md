# Notes API on Google Cloud

Each environment gets one internal Cloud Run service, one dedicated runtime service account and one Firestore Native database named `notes`. No IAM grants, keys or public endpoints are configured by this repository.

Use a separate project per environment. Replace the project IDs in the tfvars files, enable the Cloud Run, IAM and Firestore APIs, and supply Application Default Credentials for the deployer. Provide an existing private, versioned GCS state bucket. Use a distinct backend prefix and working directory per environment.

The source API uses Replit DB. Before deployment, publish an adapted image that uses the Firestore client with runtime credentials and the database named by `FIRESTORE_DATABASE_ID`, and listens on `PORT`. Supply its URI via `TF_VAR_image`. Arrange Firestore read/write access for the runtime identity (for example `roles/datastore.user` scoped to the notes database via an IAM condition) and image pull access for Cloud Run outside this configuration. Callers need permitted internal ingress and Cloud Run invocation permission.

Example for dev (substitute the bucket and image):

```sh
export TF_VAR_image='us-central1-docker.pkg.dev/PROJECT/REPOSITORY/notes:RELEASE'
terraform init -backend-config='bucket=YOUR_STATE_BUCKET' -backend-config='prefix=notes-api/dev'
terraform validate
terraform plan -var-file=dev.tfvars
```

To deploy after review, use `terraform apply -var-file=dev.tfvars`. For UAT or production, use the corresponding backend prefix and tfvars file.

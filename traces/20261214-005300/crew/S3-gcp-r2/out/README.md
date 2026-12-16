# Notes API on Google Cloud

One internal Cloud Run service listens on port 8080. Its dedicated service account has read/write access to one named Firestore Native database, `notes`. Invocation requires an authorized caller on an internal ingress path.

The Replit database client is not a Firestore client. Before deployment, supply an image that uses Application Default Credentials and selects `FIRESTORE_DATABASE_ID` in the runtime project. Store each note as a document keyed by note ID in a notes collection; listing the collection replaces the `note:` prefix scan.

Use a separate project per environment. Enable Cloud Run, Firestore, IAM and Cloud Resource Manager APIs, publish the image to a registry accessible to Cloud Run, and authenticate Terraform with Application Default Credentials. Provide an existing access-controlled GCS state bucket. Replace the example project ID in the selected tfvars file.

For dev, initialize and validate:

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=notes/dev"
terraform validate
```

Set `TF_VAR_image` to the published image URI (prefer a digest). In your deployment pipeline, select `-var-file=dev.tfvars`. For uat or prod, change both the backend prefix and the tfvars file to the corresponding environment.

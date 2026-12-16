# Notes API on Google Cloud

Each environment gets one IAM-authenticated Cloud Run HTTP service on port 8080 and one named Firestore Native database for durable key/value storage. The service uses a dedicated keyless identity with read/write access limited to that database. No public invocation grant is created.

The original `@replit/database` client cannot use Firestore. Before deployment, publish an adapted application image: initialize the Firestore client with Application Default Credentials and `databaseId` from `FIRESTORE_DATABASE_ID`. Use one `notes` collection with the note ID as the document key and `text` as a field. Listing the collection replaces the `note:` prefix scan; get, set and delete operate on individual documents.

Use a separate project per environment. Enable the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs, ensure Cloud Run can pull the image, and authenticate Terraform with permission to create the resources and manage the conditional project IAM grant. Supply an existing restricted GCS state bucket. Replace the project placeholders in the tfvars files.

Example for dev (use the matching prefix and tfvars file for uat or prod):

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=notes/dev"
export TF_VAR_image="$NOTES_IMAGE"  # published image URI, preferably digest-pinned
terraform validate
terraform apply -var-file=dev.tfvars
```

Use `terraform output -raw service_url` to find the endpoint. Callers need Cloud Run Invoker permission and an identity token for that URL.

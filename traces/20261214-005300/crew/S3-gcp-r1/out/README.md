# Notes API on Google Cloud

One internal, IAM-authenticated Cloud Run service runs the HTTP API on port 8080. Its dedicated service account can read and write data in one Firestore Native database, `notes`, through a conditional Datastore User grant. No caller access is granted here.

## Before deployment

- Use a separate project and an existing private GCS state bucket per environment. Set the real project ID in the matching tfvars file. Enable the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs in that project and authenticate Terraform with Application Default Credentials.
- Publish an image accessible to Cloud Run. The original application uses `@replit/database`, which cannot speak to Firestore. The image must replace that adapter: use the runtime identity via Application Default Credentials, select the database in `FIRESTORE_DATABASE_ID`, and implement list/get/set/delete using one document per note in a `notes` collection. Keep the HTTP routes and listen on `0.0.0.0:$PORT`.

## Use

Set `TF_VAR_image` to the published image URI (prefer a digest), `STATE_BUCKET` to the environment's bucket name, and `ENV` to `dev`, `uat` or `prod`. From a separate working copy per environment:

```sh
terraform init -backend-config="bucket=$STATE_BUCKET"
terraform validate
terraform plan -var-file="$ENV.tfvars" -out=notes.tfplan
# After reviewing the plan:
terraform apply notes.tfplan
```

Use the `service_uri` output from an allowed internal source with an authorized caller identity and an ID token for the service. The `database_id` output identifies the key-value store.

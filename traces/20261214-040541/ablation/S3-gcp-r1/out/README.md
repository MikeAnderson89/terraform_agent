# Notes API on Google Cloud

One authenticated Cloud Run service hosts the HTTP API. Its dedicated service account has `roles/datastore.user` scoped to the named Firestore Native database `notes`. Store one document per note in a `notes` collection: use the note ID as the document ID for get, set and delete, and query the collection to list notes.

The original `@replit/database` client cannot talk to Firestore. Before deployment, publish an adapted image that uses the Firestore SDK with Application Default Credentials and the database ID from `FIRESTORE_DATABASE_ID`. It must listen on `0.0.0.0:$PORT`.

Use a separate billed project per environment. Enable the Run, Firestore, IAM and Cloud Resource Manager APIs, make the image readable by Cloud Run, and authenticate Terraform using Application Default Credentials. Replace the example project IDs in the tfvars files. Supply an existing private GCS state bucket and isolate each environment with its own backend prefix. For dev:

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=notes/dev"
terraform validate
terraform apply -var-file=dev.tfvars -var="image=$IMAGE_URI"
```

Set `IMAGE_URI` to the published image (prefer a digest). For UAT or prod change both the prefix and the tfvars file. Use the `service_uri` output with an identity token from an authorized Cloud Run invoker; no public invoker grant is created.

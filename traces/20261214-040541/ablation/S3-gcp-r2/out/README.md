# Notes API on Google Cloud

One IAM-authenticated Cloud Run service hosts the Express API. Its dedicated service account has data access scoped to one named Firestore database for note keys and values. No public invoker grant or service account key is created.

The original `@replit/database` client does not speak Firestore. Supply an adapted image that uses the Firestore SDK with application default credentials and `FIRESTORE_DATABASE_ID`. Use note IDs as document keys in a `notes` collection, list that collection for GET, write a text field for POST, and delete by ID for DELETE. Listen on `0.0.0.0:$PORT`.

Use a separate project per environment. Enable the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs, publish the image where Cloud Run can pull it, and replace the example project and image in the matching tfvars. Provide deployment credentials via application default credentials. Use an existing restricted GCS state bucket and a distinct backend prefix per environment. For dev:

```sh
terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=notes/dev"
terraform validate
terraform apply -var-file=dev.tfvars
```

For UAT or production change both the prefix and tfvars file. Call the service URI using an identity token from an authorized Cloud Run invoker.

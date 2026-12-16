# Notes API on Google Cloud

One internal, IAM-authenticated Cloud Run service runs the HTTP API on port 8080 as its own keyless service account. One named Firestore Native database supplies persistent key/value storage. A conditional Datastore User grant limits the runtime's data access to that database. No public invoker is granted.

The original application uses `@replit/database`, which is not a Firestore client. Before deployment, publish a compatible image: use the Firestore server SDK with application default credentials and the database ID from `FIRESTORE_DATABASE_ID`. Map each note ID to a document in a `notes` collection; list the collection and read, set or delete individual documents. Keep the existing HTTP interface and listen on `0.0.0.0:$PORT`.

Use a separate project per environment with billing and the Cloud Run, Firestore, IAM and Cloud Resource Manager APIs enabled. Ensure Cloud Run can pull the image and the deployer can manage the declared resources and act as the runtime account. Prepare a private GCS state bucket outside this configuration. Replace the example project IDs in the tfvars files.

Example for dev (substitute the existing bucket and image):

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=notes/dev"
export TF_VAR_image="$NOTES_IMAGE"
terraform validate
terraform plan -var-file=dev.tfvars
```

After review, deploy with `terraform apply -var-file=dev.tfvars`. For UAT or production, change both the backend prefix and the tfvars file together. Access the service URI from an allowed internal source with an identity token and an existing Run Invoker grant.

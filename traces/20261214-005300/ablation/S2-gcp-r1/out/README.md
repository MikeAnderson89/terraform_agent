# Quote API on Cloud Run

Each deployment creates one internal Cloud Run v2 service and one dedicated runtime service account with no role grants or keys. Quotes are stored in the application code; no database is provisioned.

Use a separate project per environment. Enable the Cloud Run and IAM APIs, configure Application Default Credentials for deployment, and publish the application image to a repository accessible to Cloud Run. The image must serve HTTP on port 8080 and respond to `/healthz`. Replace the sample project ID and image in the corresponding tfvars file.

Use an existing access-controlled GCS state bucket. Initialize with a separate state prefix for each environment; for example, from a fresh working directory for dev:

```sh
terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=quote-api/dev"
terraform validate
terraform plan -var-file=dev.tfvars -out=dev.tfplan
terraform apply dev.tfplan
```

For uat or prod, use a fresh working directory and substitute the matching prefix, variable file and plan name. To call `/quote`, use an authenticated caller with Cloud Run Invoker access from an allowed internal source. This configuration does not grant caller access.

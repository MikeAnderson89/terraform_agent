# Quote API on Google Cloud

`main.tf` creates one Cloud Run service for the in-memory Flask API and one dedicated keyless runtime service account. The container listens on port 8080 and Cloud Run checks `/healthz` at startup. No database, storage, or IAM grants are provisioned.

Use a separate Google Cloud project per environment, with the Cloud Run and IAM APIs enabled. Publish the application image to a registry accessible to Cloud Run, then replace the example project and image in the corresponding tfvars file. Prefer an image digest for repeatable releases. Authenticate Terraform using Application Default Credentials with access to the target project and an existing private GCS state bucket.

For dev, initialize and validate as follows (substitute your state bucket name):

```sh
terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=quote-api/dev"
terraform validate
```

In your deployment workflow, select `-var-file=dev.tfvars`. For uat or prod, use the matching state prefix and tfvars file together. After deployment, authorized callers can send a Google-signed ID token with the service URL as audience and request `/quote` or `/healthz` at `service_url`.

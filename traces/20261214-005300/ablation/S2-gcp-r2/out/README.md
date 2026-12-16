# Quote API on Cloud Run

Each environment uses a separate project. Terraform creates one internal-ingress Cloud Run v2 service and one dedicated runtime service account. The stateless Flask API needs no database or project-level runtime roles. No invocation permissions are granted here.

Enable the Cloud Run and IAM APIs, publish the application image to a registry accessible by Cloud Run, and update the selected tfvars file with its image URI and project ID. The image must listen on port 8080. Authenticate Terraform with Application Default Credentials and use an existing private GCS state bucket.

For dev, initialize and validate:

```sh
terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=quote-api/dev"
terraform validate
```

In your deployment environment, review `terraform plan -var-file=dev.tfvars -out=dev.tfplan` before running `terraform apply dev.tfplan`. For uat or prod, reinitialize with the matching state prefix and use the matching tfvars file. From an allowed internal source, an authorized Cloud Run invoker can request `/quote` or `/healthz` with an identity token for the service URI.

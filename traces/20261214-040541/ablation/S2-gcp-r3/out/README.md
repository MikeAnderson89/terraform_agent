# Flask on Cloud Run

Each environment gets one internal-ingress Cloud Run service and its own runtime service account, with no application IAM roles or public invoker grants. Cloud Run supplies `PORT=8080` to the container.

Use a separate project per environment. Enable the Cloud Run and IAM APIs, publish the application image to an existing registry accessible to Cloud Run, and replace the sample project and image in the corresponding tfvars file. Prefer an immutable image digest for releases.

Authenticate with Application Default Credentials. Use an existing access-controlled GCS state bucket and a distinct prefix per environment. For example, to prepare and review dev:

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=flask/dev"
terraform validate
terraform plan -var-file=dev.tfvars
```

For UAT or production, change both the backend prefix and the tfvars filename. After review, deploy with `terraform apply -var-file=dev.tfvars` (substituting the selected environment). Call the service from an allowed internal source with an identity authorized to invoke it.

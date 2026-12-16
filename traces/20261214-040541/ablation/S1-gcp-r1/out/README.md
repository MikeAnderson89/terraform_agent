# Flask runtime on Google Cloud

Each environment has one internal Cloud Run service and its own runtime service account. Cloud Run supplies `PORT=8080`. The application needs no Google Cloud roles, and this configuration grants none. Calling the service requires an allowed internal ingress path and invoker permission.

Use a separate project per environment with the Cloud Run and IAM APIs enabled. Build and publish the Flask image beforehand, ensure Cloud Run can pull it, and replace the example project and image in the matching tfvars file. Prefer a release image pinned by digest. Authenticate Terraform with Application Default Credentials.

Use an existing access-controlled GCS state bucket. From a separate checkout per environment, initialize with a distinct state prefix and validate (dev example):

```sh
terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask/dev"
terraform validate
```

For deployment in your authorized environment, review the changes with `terraform plan -var-file=dev.tfvars -out=release.tfplan`, then run `terraform apply release.tfplan` after approval. For uat or prod, change both the state prefix and the variable file. The `service_uri` output identifies the endpoint.

# Harbor Lane Flask service

This stack runs the bakery site in one Cloud Run service. Cloud Run sets `PORT` to 8080. The service runs as its own service account with no project roles granted here. Invocation requires IAM authorization; the stack grants no public access.

Use a separate GCP project and state prefix per environment. Enable the Cloud Run and IAM APIs, publish the application image to a registry accessible to Cloud Run, and replace the example project and image in the matching tfvars file. Prefer an image digest for reproducible releases. Authenticate Terraform with Application Default Credentials and use an existing access-controlled GCS state bucket.

For dev, initialize and validate with:

```sh
terraform init -reconfigure -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=harbor-lane/dev"
terraform validate
```

When deploying, run `terraform plan -var-file=dev.tfvars -out=dev.tfplan`, review it, then run `terraform apply dev.tfplan`. For uat or prod, reinitialize with the matching state prefix and use the corresponding tfvars file. The `service_uri` output gives the endpoint for authorized callers.

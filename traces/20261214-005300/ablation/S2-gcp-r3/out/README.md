# Quote API on Cloud Run

Each deployment creates one internal Cloud Run v2 service and its own keyless runtime service account. The Flask API serves `/quote` and `/healthz` on port 8080. It needs no database or project IAM grants. Callers need an allowed internal network path and Cloud Run invoker permission.

Use a separate project per environment with the Cloud Run and IAM APIs enabled. Publish an image of the app that listens on `0.0.0.0:8080`. Replace the example project and image in the matching tfvars file. Authenticate Terraform with Application Default Credentials authorized to create the resources, act as the runtime account and access the state bucket.

Use an existing private GCS state bucket. From a fresh working directory per environment, initialize with an environment-specific prefix (dev example):

```sh
terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=quote-api/dev"
terraform validate
terraform plan -var-file=dev.tfvars -out=deploy.tfplan
terraform apply deploy.tfplan
```

For uat or prod, change both the state prefix and the tfvars file; selecting a tfvars file alone does not isolate state.

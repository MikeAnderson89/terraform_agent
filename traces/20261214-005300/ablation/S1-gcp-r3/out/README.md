# Harbor Lane Bakery

This module runs the Flask site on one internal Cloud Run v2 service using one dedicated, keyless service account. It creates no database or IAM grants. Callers need an allowed internal network path and Cloud Run invoker access.

Use a separate project and pre-existing private GCS state bucket for each environment. Enable the Cloud Run and IAM APIs and configure Application Default Credentials with deployment and state access. Publish the application image beforehand; it must listen on port 8080, for example with `gunicorn --bind 0.0.0.0:8080 app:app`.

Replace the project ID in the chosen tfvars file. From a clean checkout for that environment, set `STATE_BUCKET` to its bucket name and `TF_VAR_image` to its published image reference (export both). For dev:

```sh
terraform init -backend-config="bucket=$STATE_BUCKET"
terraform validate
terraform plan -var-file=dev.tfvars -out=site.tfplan
terraform apply site.tfplan
```

Review the plan before applying. For UAT or production, use the corresponding bucket, image and tfvars file.

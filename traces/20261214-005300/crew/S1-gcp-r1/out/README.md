# Flask on Cloud Run

This configuration creates one Cloud Run service and its dedicated, keyless runtime service account. The container serves both the pages and static assets on port 8080; Cloud Run checks `/healthz` at startup. No public invoker grant or runtime project role is created.

Use a separate project and Terraform workspace per environment. Enable the Cloud Run and IAM APIs, publish the application image to a registry accessible to Cloud Run, and edit the matching tfvars file with the project and image reference (prefer an immutable digest). The image must include the templates and static assets and start the server listening on `0.0.0.0:$PORT`.

Authenticate Terraform with Application Default Credentials. Supply an existing access-controlled GCS state bucket at initialization. For development:

```sh
terraform init -backend-config="bucket=YOUR_STATE_BUCKET"
terraform workspace select -or-create dev
terraform validate
terraform apply -var-file=dev.tfvars
terraform output -raw service_url
```

For UAT or production, select `uat` or `prod` and use the corresponding tfvars file. To call the endpoint, use an identity with `roles/run.invoker` and send an ID token for the service URL.

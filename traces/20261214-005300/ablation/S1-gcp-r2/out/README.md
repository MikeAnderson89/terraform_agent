# Harbor Lane Bakery on Cloud Run

This configuration creates one Cloud Run v2 service and its dedicated runtime service account. The Flask site needs no database. The service accepts external ingress but requires an authorized invoker; no IAM grants or account keys are created.

Use a different project for each environment. Enable the Cloud Run and IAM APIs, publish the application image in a registry accessible to Cloud Run, and update the matching tfvars file with the project and image reference (prefer a release digest). The container must listen on `0.0.0.0:$PORT` and serve `/healthz`.

Configure Application Default Credentials for a deployer with access to the state bucket and permission to create the resources and act as the runtime identity. Replace the backend bucket placeholder with an existing access-controlled, versioned GCS bucket. Use a separate workspace per environment so their state stays distinct. For dev:

```sh
terraform init
terraform workspace select -or-create dev
terraform validate
terraform apply -var-file=dev.tfvars
terraform output service_uri
```

For uat or prod, change both the workspace and the tfvars filename together.

# Flask on Cloud Run

Each environment uses a separate project with one internal Cloud Run HTTP service and one dedicated runtime service account. The account receives no project roles. Cloud Run supplies `PORT=8080`; the image must start the app listening on `0.0.0.0:$PORT`.

Enable the Cloud Run and IAM APIs, publish the application image somewhere Cloud Run can pull it, and replace the example project and image in the selected tfvars file. Use Application Default Credentials authorized to manage the service and its identity. Supply an existing access-controlled GCS state bucket.

For dev, initialize and validate with:

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=flask/dev"
terraform validate
```

For deployment, use `terraform apply -var-file=dev.tfvars`. For uat or prod, reinitialize with the matching state prefix before using its tfvars file. Requests must originate from a permitted internal source and use an identity authorized to invoke the service; no caller grants are created here.

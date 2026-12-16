# Quote API on Cloud Run

Each environment uses one project, one Cloud Run service, and one dedicated runtime service account with no role grants. The service runs the supplied application image on port 8080 and checks `/healthz` at startup. Quotes are in memory; no database is provisioned.

Supply an existing GCS state bucket, Application Default Credentials, and a project with the Cloud Run and IAM APIs enabled. Replace the example project IDs in the tfvars files. Publish an image that starts the Flask application and is accessible to Cloud Run. Set `TF_VAR_image` to its image reference.

Initialize with `terraform init -backend-config="bucket=YOUR_STATE_BUCKET"`. Use a matching workspace and var file for each environment; for example:

```sh
terraform workspace select -or-create dev
terraform validate
terraform apply -var-file=dev.tfvars
```

Use `uat` or `prod` in both places for those environments. An authorized Cloud Run invoker can request `/quote` or `/healthz` at `terraform output -raw service_url` with an identity token for the service URL. No anonymous access is granted.

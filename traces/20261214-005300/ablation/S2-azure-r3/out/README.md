# Quote API on Azure Container Apps

Each stage gets one Container Apps environment, one HTTPS Container App and one managed identity dedicated to that app. `/quote` is public; `/healthz` is the readiness endpoint. Quotes are stored in the image, so there is no database.

## Deployment

1. Publish a publicly pullable image built from the application, with its requirements installed and `gunicorn --bind 0.0.0.0:8080 app:app` as its startup command. Set `TF_VAR_app_image` to the image reference, preferably pinned by digest.
2. Provide an existing resource group matching the selected tfvars file, and an existing private Azure Blob state container. Replace the example backend names in `backend.tf`. Authenticate to Azure, set `ARM_SUBSCRIPTION_ID`, and ensure the operator has state blob access and permission to manage the three resources.
3. From this directory run the following, substituting `uat` or `prod` for `dev` as needed. Keep the stage and state key paired to isolate deployments.

```sh
stage=dev
terraform init -reconfigure -backend-config="key=quote/${stage}.tfstate"
terraform validate
terraform apply -var-file="${stage}.tfvars"
terraform output -raw quote_url
```

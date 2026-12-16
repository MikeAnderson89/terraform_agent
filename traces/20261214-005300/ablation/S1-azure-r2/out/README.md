# Harbor Lane Bakery on Azure

Each deployment creates one Container Apps environment, one public HTTPS Container App, and one user-assigned identity dedicated to that app. The site is stateless and needs no database. Azure forwards requests to Gunicorn on port 8080 and checks readiness at `/healthz`.

## Deploy

Use Terraform 1.17 or later (1.x). Provide an existing `rg-bakery-<stage>` resource group in an Azure Container Apps region and an existing Azure Storage container for remote state. Authenticate with Azure CLI or workload identity, set `ARM_SUBSCRIPTION_ID`, and ensure the deploying principal can manage the app resources and access state blobs. Publish the app as a publicly pullable image containing `app.py`, templates, static assets, and the packages in `requirements.txt`, with the application directory as its working directory.

In a separate working copy for each stage, set `STAGE` to `dev`, `uat`, or `prod`. Set `STATE_RG`, `STATE_ACCOUNT`, and `STATE_CONTAINER` to your backend names and `TF_VAR_image` to the exported image reference (prefer a digest). Export `TF_VAR_image` so Terraform can read it.

```sh
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_RG" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=$STATE_CONTAINER" \
  -backend-config="key=bakery/$STAGE.tfstate"
terraform validate
terraform apply -var-file="$STAGE.tfvars"
terraform output -raw site_url
```

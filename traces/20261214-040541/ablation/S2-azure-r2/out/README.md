# Quote API on Azure

Each deployment creates one resource group, a Container Apps environment, and one HTTPS Container App with its own user-assigned identity and no role grants. Ingress forwards to `PORT=8080`. The API serves `/quote` and `/healthz`; it needs no database or storage.

Use Terraform 1.17 or later within 1.x. Package the application and its Python dependencies in a publicly pullable image that starts `app.py`. Set `TF_VAR_image` to its image reference. Authenticate to Azure CLI and set `ARM_SUBSCRIPTION_ID`. Provide an existing Azure Storage account and private `tfstate` container accessible to your identity for remote state.

Set `ENV` to `dev`, `uat`, or `prod`, and set `STATE_RG` and `STATE_ACCOUNT` to the backend resource group and storage account. Use the same environment for both the state key and variable file:

```sh
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_RG" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="key=quotes/$ENV.tfstate"
terraform validate
terraform plan -var-file="$ENV.tfvars" -out=deployment.tfplan
terraform apply deployment.tfplan
curl "$(terraform output -raw api_url)/healthz"
```

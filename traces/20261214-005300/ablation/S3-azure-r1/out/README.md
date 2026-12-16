# Notes API on Azure

Each environment gets one Container App, one Container Apps environment and one dedicated user-assigned managed identity. The API listens on port 8080, with HTTPS ingress limited to its environment because the sample has no authentication. Notes live in an Azure Storage table in its own storage account. The identity has Storage Table Data Contributor on that table only; shared-key access is disabled.

## Deployment inputs

Supply a publicly pullable Linux image using `TF_VAR_api_image`, preferably pinned by digest. The source API uses `@replit/database` and cannot use Azure Tables unchanged. Before deployment, package a version that uses `TABLE_ENDPOINT`, `TABLE_NAME` and managed identity (`AZURE_CLIENT_ID`) for its notes operations.

Use Terraform 1.17 or later within 1.x. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Provide an existing resource group matching the selected tfvars and register the Microsoft.App, Microsoft.OperationalInsights, Microsoft.ManagedIdentity and Microsoft.Storage providers. The deployer needs permission to manage the resources and assign the table role.

Use an existing private Azure Blob state container and grant the operator Storage Blob Data Contributor access. For example, set `STATE_GROUP`, `STATE_ACCOUNT`, `STATE_CONTAINER` and select an environment:

```sh
ENV=dev # or uat or prod
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_GROUP" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=$STATE_CONTAINER" \
  -backend-config="key=notes/$ENV.tfstate"
terraform validate
terraform plan -var-file="$ENV.tfvars" -out=notes.tfplan
terraform apply notes.tfplan
```

Reinitialize with the corresponding state key when changing environments. The API FQDN output is internal, not a public endpoint.

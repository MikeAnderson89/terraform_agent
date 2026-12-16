# Notes API on Azure

Creates a Container Apps environment, one HTTPS API, its dedicated managed identity, and an Azure Storage table for notes. The identity gets Storage Table Data Contributor only on that table.

Supply an existing resource group and GPv2 account in Azure public cloud. The account must allow Table access from the workload and deployment runner. The deployer needs resource creation, table creation and role assignment permissions. Supply a publicly pullable API image (prefer a digest) listening on port 8080. The source uses Replit Database: adapt the image to use Azure Tables with `TABLE_ENDPOINT`, `TABLE_NAME` and the managed identity selected by `AZURE_CLIENT_ID` before deployment. The endpoint is public; implement any required API authorization in the image.

Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Provide `TF_VAR_resource_group_name`, `TF_VAR_storage_account_name` and `TF_VAR_image`. Use an existing remote state container with Blob Data Contributor access. From a separate working copy per environment, initialize with its own backend key:

```sh
terraform init -backend-config="storage_account_name=$STATE_ACCOUNT" -backend-config="container_name=$STATE_CONTAINER" -backend-config="key=notes/dev.tfstate"
terraform validate
terraform plan -var-file=dev.tfvars
```

Use matching keys and variable files for uat and prod. Review changes before deployment.

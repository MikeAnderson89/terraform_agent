# Notes API on Azure

Each environment has one resource group. A Container App serves HTTPS on a public hostname and forwards to port 8080. One Azure Storage table holds the notes. Only the API's dedicated user-assigned identity receives Storage Table Data Contributor from this configuration, scoped to that table.

## Application prerequisite

The original `@replit/database` client cannot use Table Storage. Supply a publicly pullable image of the API adapted to `@azure/data-tables`: connect using `TABLE_ENDPOINT`, `TABLE_NAME` and a managed identity credential selected by `AZURE_CLIENT_ID`. Store notes under partition key `note` and use the note ID as row key for list, get, upsert and delete. Start the HTTP server on `0.0.0.0:8080`. Terraform does not build or publish the image. The original routes have no user authentication; public ingress exposes them to anyone with the URL.

## Use

Use Terraform 1.17.2 or later within 1.x. Authenticate to Azure, set `ARM_SUBSCRIPTION_ID`, and use a deployment identity authorized to create the resources and assign the table role. Pre-create a remote state storage account and private `tfstate` container; grant the operator Storage Blob Data Contributor there. For dev:

```sh
terraform init -reconfigure -backend-config="resource_group_name=$STATE_RG" -backend-config="storage_account_name=$STATE_ACCOUNT" -backend-config="key=notes/dev.tfstate"
export TF_VAR_image="$NOTES_IMAGE"  # Set NOTES_IMAGE to your image reference first.
terraform validate
terraform plan -var-file=dev.tfvars -out=dev.tfplan
terraform apply dev.tfplan
terraform output -raw api_url
```

For uat or prod, change both the backend key and the tfvars/plan filenames. Use an immutable image digest for repeatable deployments. Protect remote state and local plans as sensitive data.

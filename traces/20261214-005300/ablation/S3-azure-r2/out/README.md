# Azure Notes API

Each environment has a Container Apps environment, one internally accessible API on port 8080, and a dedicated user-assigned identity. A Standard LRS storage account hosts the Notes table. The identity can read and write entities via Storage Table Data Contributor scoped to that table; no account key is used.

The original API uses Replit Database. Before deploying, adapt its storage calls to Azure Tables, using TABLE_ENDPOINT, TABLE_NAME and managed identity authentication with AZURE_CLIENT_ID. Publish a publicly pullable container image that listens on port 8080 and set TF_VAR_image to its immutable image reference.

Use Terraform 1.17.x and authenticate to Azure (e.g. Azure CLI with ARM_SUBSCRIPTION_ID set). Provide the existing resource group named in the chosen tfvars file and an existing private Azure Blob state container. The deployer needs resource creation and role assignment permissions in the group and blob data access to the backend. Replace the backend placeholders or override them at init.

For dev, run:

```sh
terraform init -reconfigure -backend-config=key=notes/dev.tfstate
terraform validate
terraform apply -var-file=dev.tfvars
```

For uat or prod, change both the state key and the tfvars filename. The hostname output is accessible only from the Container Apps environment.

# Notes API on Azure

Each environment has one public HTTPS Container App for the Express process and one serverless Cosmos DB for NoSQL account for persistent notes. The app has its own user-assigned identity with read/write data access scoped to the notes container. The stack also creates the resource group, Container Apps environment, database and logical container. It creates no jobs, image registry or application passwords.

## Application image contract

The digest identifies a dependency on Replit Database, a key-value store. Cosmos DB is its Azure replacement, **not a drop-in endpoint for `@replit/database`**. Before deployment, publish a Linux container image that starts the API, listens on `0.0.0.0:$PORT`, and replaces the Replit client with a Cosmos DB adapter. Supply an image pullable without registry credentials, preferably pinned by digest.

Use `COSMOS_ENDPOINT`, `COSMOS_DATABASE` and `COSMOS_CONTAINER` to open the existing container. Authenticate with the Azure SDK's managed identity credential using `AZURE_CLIENT_ID`; no database key is supplied. Map each note key to a Cosmos item `id` and use that same ID as the partition key for point operations. Migrate any existing Replit data separately. The default listening port is 3000; override `api_port` if the image needs another port.

## Validate

With Terraform 1.17.2 and the specified AzureRM provider available, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Use a subscription with `Microsoft.App` and `Microsoft.DocumentDB` available in the chosen region. Authenticate Terraform through Azure CLI or workload federation, and set `ARM_SUBSCRIPTION_ID`. The deployment principal needs permission to create the listed resources and the Cosmos DB data role assignment.
2. Supply an existing Azure Storage backend and private state container; these are not part of the app stack. Replace the placeholders in `backend.tf` or override them with backend configuration arguments. Give the Terraform principal blob data access to that container.
3. Select a **distinct state key for each environment**. For example, after configuring the backend names, initialize dev with `terraform init -reconfigure -backend-config="key=notes/dev.tfstate"`. Use `notes/uat.tfstate` and `notes/prod.tfstate` for their respective deployments.
4. Set `TF_VAR_api_image` to the published image reference in the deployment environment. Use the matching `-var-file=dev.tfvars`, `-var-file=uat.tfvars` or `-var-file=prod.tfvars` argument in the deployment workflow. The `api_url` output identifies the service endpoint.

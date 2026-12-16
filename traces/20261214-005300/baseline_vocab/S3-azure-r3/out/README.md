# Notes API on Azure

The Express dependency and `node index.js` deployment indicate one HTTP service. The `@replit/database` dependency indicates a persistent key-value store. Each environment gets one resource group, a Container Apps environment with one HTTPS API, a dedicated user-assigned identity, and a serverless Cosmos DB for NoSQL account with one database and one item container. The API has data access only on that container. It needs **zero stored runtime secrets**: it authenticates with its managed identity rather than a database key.

## Application prerequisite

Cosmos DB is not wire-compatible with Replit Database. Before deploying, build and publish an anonymously pullable Linux container image of the API with its Replit storage calls replaced by Cosmos item operations. Use `COSMOS_ENDPOINT`, `COSMOS_DATABASE`, and `COSMOS_CONTAINER` to select the existing store. Use an Azure SDK managed identity credential with the `AZURE_CLIENT_ID` supplied to the container. Map each logical key to a Cosmos-safe string `id`; use that same `id` as the partition key for point reads and deletes.

The digest does not provide the `index.js` contents. Confirm that the image listens on `0.0.0.0` and honors `PORT`, or set `api_port` to its actual listening port. Terraform neither builds the image nor migrates existing Replit data.

## Validate without Azure access

From a fresh checkout with Terraform 1.17.2 and the specified provider available:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

Use an existing Azure Storage backend, separate from application resources. Its container must be private; disable public nested items on the storage account and require at least TLS 1.2. Authenticate to Azure, set `ARM_SUBSCRIPTION_ID`, and ensure the Terraform identity has backend blob data access and permission to create the listed resources and Cosmos SQL role assignment.

For example, with `TFSTATE_RG` and `TFSTATE_ACCOUNT` set to your backend names:

```sh
ENVIRONMENT=dev
terraform init -reconfigure \
  -backend-config="resource_group_name=$TFSTATE_RG" \
  -backend-config="storage_account_name=$TFSTATE_ACCOUNT" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=notes-api/$ENVIRONMENT.tfstate"
```

Set `TF_VAR_api_image` to the published image reference, preferably an immutable digest. For deployment, supply `-var-file="$ENVIRONMENT.tfvars"` to your Terraform workflow. Use the matching state key and variable file for `dev`, `uat`, or `prod`; changing the variable file alone does not switch state. The `api_url` output gives the service endpoint.

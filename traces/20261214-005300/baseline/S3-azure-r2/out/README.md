# Notes API on Azure

The digest indicates one Express service and a Replit key/value database dependency. Each environment gets a resource group, a Container Apps environment, one HTTPS API, and a serverless Cosmos DB for NoSQL account with one database and one notes container. The API has its own user-assigned identity with read/write data access scoped to that container. Cosmos account-key authentication is disabled.

## Application image contract

Cosmos DB is the Azure replacement for the key/value store, not a drop-in endpoint for `@replit/database`. Before deployment, publish a Linux image that starts the API, listens on `0.0.0.0:$PORT`, and uses a Cosmos DB adapter. No registry is provisioned: supply an image that Container Apps can pull without registry credentials.

The adapter should use `COSMOS_ENDPOINT`, `COSMOS_DATABASE`, and `COSMOS_CONTAINER` to open the existing container, not try to create it. Use an Azure Identity managed identity credential with `AZURE_CLIENT_ID`. Store each note under a unique, Cosmos-compatible string `id`; that same string is its partition key for point reads, updates, and deletes. Migrating existing Replit data, if any, is separate from infrastructure deployment.

## Usage

For a schema check without Azure credentials:

```sh
terraform init -backend=false
terraform validate
```

For deployment, authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Use an existing protected Azure Blob state container; the Terraform identity needs blob data access there and permissions to create the application resources and Cosmos data role assignment in the target subscription.

Initialize the backend with your actual names and an environment-specific key, for example:

```sh
ENV=dev
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_RESOURCE_GROUP" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=$STATE_CONTAINER" \
  -backend-config="key=notes-api/$ENV.tfstate"
```

Set `TF_VAR_app_image` to the published image reference. Use `-var-file="$ENV.tfvars"` for deployment operations. Keep the state key and variable file paired when switching between `dev`, `uat`, and `prod`; the variable file alone does not switch state. The `api_url` output gives the service endpoint.

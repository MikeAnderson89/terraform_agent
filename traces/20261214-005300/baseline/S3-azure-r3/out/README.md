# Notes API on Azure

Each environment has one public HTTPS Container App for the Express API and one Cosmos DB for NoSQL container for persistent notes. The app has a dedicated managed identity with data access scoped to that container. Cosmos DB account-key authentication is disabled.

## Application prerequisite

The `@replit/database` client does not speak the Cosmos DB protocol. Before deploying, build a Linux container image that replaces that client's storage operations with Cosmos DB operations. Map each note key to a valid Cosmos item `id` and use that same identifier as the partition key for point reads and deletes. Migrate existing notes separately if they must be retained.

The image must start the API, listen on `0.0.0.0` at `PORT` (default `3000`), and use `COSMOS_ENDPOINT`, `COSMOS_DATABASE`, and `COSMOS_CONTAINER`. Authenticate with the managed identity identified by `AZURE_CLIENT_ID` rather than an account key. Publish the image somewhere Container Apps can pull without registry credentials, and set `TF_VAR_api_image` to its image reference, preferably pinned by digest.

## Validation

With Terraform 1.17.2 and the specified provider available, validate without accessing remote state:

```sh
terraform init -backend=false
terraform validate
```

## Environment setup

Use an existing Azure Storage backend. Replace the placeholder backend coordinates in `backend.tf` or override them with `-backend-config` during initialization. Authenticate to Azure outside the repository, set `ARM_SUBSCRIPTION_ID`, and grant the operator access to the state blob and permission to manage the application resources and Cosmos DB data-role assignment.

Select the **same environment** for both the state key and the variable file. For example, initialize dev state with:

```sh
terraform init -reconfigure -backend-config="key=notes-api/dev.tfstate"
```

Use `-var-file=dev.tfvars` for deployment operations against that state. For UAT or production, substitute `uat` or `prod` in both places. The `api_url` output identifies the service endpoint.

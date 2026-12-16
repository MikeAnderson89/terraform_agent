# Notes API on Azure

The Node startup command and Express dependency indicate one long-running HTTP API. The Replit Database dependency indicates a key-value store. This configuration creates a resource group, a Container Apps environment with one HTTPS API, and a serverless Cosmos DB for NoSQL account with one database and one container. The API has its own user-assigned identity with data access scoped to that container. Runtime secrets: **0**. Hosted language models: **0**.

## Application image contract

The Replit client cannot use a Cosmos endpoint directly. Before deploying, replace the Replit storage calls in the application with a Cosmos adapter, build the image, and publish it to a registry from which Container Apps can pull anonymously. Terraform does not build the image or migrate existing notes.

- Listen on `0.0.0.0` at `PORT` (default `3000`; the `port` input also updates ingress).
- Use `@azure/cosmos` with `COSMOS_ENDPOINT` and an Azure Identity managed identity credential selected by `AZURE_CLIENT_ID`. Open the existing `COSMOS_DATABASE` and `COSMOS_CONTAINER`; the API does not have permission to provision them.
- Store one document per key. Map the key to a Cosmos-safe string `id` and use that same `id` as the partition key for point reads, updates, and deletes. No connection string or Replit credential is required.

## Terraform setup

Use Terraform 1.17.2 and set `ARM_SUBSCRIPTION_ID` for the target subscription. Authenticate to Azure with your usual CLI or federated deployment identity. The deployment identity needs permission to create the resources, including Cosmos SQL data-role assignments.

For local schema validation in a fresh checkout, no Azure backend connection is needed:

```sh
terraform init -backend=false
terraform validate
```

For remote state, use an existing private state container, replace the placeholder backend names, and grant the Terraform identity blob data access to the container. From a fresh working directory per environment, initialize with the matching state key and select the application's published image:

```sh
env_name=dev
terraform init -reconfigure -backend-config="key=notes/${env_name}.tfstate"
export TF_VAR_image='registry.example.org/team/notes-api:release-tag'
```

Replace the example image with the actual release reference. Use `-var-file="${env_name}.tfvars"` for deployment operations. For UAT or production, change both the state key and variable file together; the variable file alone does not select a different state. The `api_url` output identifies the deployed endpoint.

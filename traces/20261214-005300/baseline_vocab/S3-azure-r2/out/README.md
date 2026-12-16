# Notes API on Azure

The Node entry point and Express dependency indicate one long-running HTTP service. The `@replit/database` dependency indicates a persistent key-value store. Each environment gets one HTTPS Container App with its own user-assigned identity and one serverless Cosmos DB for NoSQL account with a database and notes container. The identity can read and write items in that container. Runtime secrets: **0**. The Azure deployment uses managed identity rather than a database key.

## Application image contract

Terraform provisions infrastructure, not an image build or a data migration. The Replit database client cannot use a Cosmos endpoint directly. Before deployment, adapt the storage calls in the application image to use `@azure/cosmos` with a managed identity credential from `@azure/identity`, selecting the identity by `AZURE_CLIENT_ID`. Open the existing `COSMOS_DATABASE` and `COSMOS_CONTAINER` at `COSMOS_ENDPOINT`; do not attempt to create them at startup. Map each application key to a Cosmos-safe document `id` and use that same value as the partition key for point operations. Migrate any existing notes separately.

Publish a Linux image that Azure Container Apps can pull without registry credentials. Configure the server to listen on `0.0.0.0:$PORT`. The default port is 3000; the digest does not include the listener implementation. Set `api_port` if the built image needs another port. The endpoint is public; this configuration does not add end-user sign-in.

## Use

1. Use Terraform 1.17.2 and authenticate the AzureRM provider, for example through Azure CLI with `ARM_SUBSCRIPTION_ID` set. The deployment principal needs permission to create the resources, assign the managed identity, and create Cosmos data-plane role assignments.
2. Supply an existing private Azure Blob state container. Grant the backend principal blob data access and replace the placeholder backend names or override them during initialization. Keep a different state key per environment; changing a `.tfvars` file alone does **not** change state.
3. Set `TF_VAR_api_image` to the published image reference, preferably pinned by digest. For a dev deployment, initialize and validate with:

   ```sh
   terraform init -reconfigure -backend-config="key=notes-api/dev.tfstate"
   terraform validate
   ```

   Use `dev.tfvars` as the variable file in the deployment workflow. For UAT or production, reinitialize with `notes-api/uat.tfstate` or `notes-api/prod.tfstate` and select the matching variable file. After deployment, `api_url` gives the service address.

For configuration-only validation in a clean checkout, use `terraform init -backend=false` followed by `terraform validate`; no state backend or image value is needed for that check.

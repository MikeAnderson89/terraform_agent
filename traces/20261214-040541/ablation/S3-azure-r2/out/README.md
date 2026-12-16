# Notes API on Azure

Each environment gets a resource group, a Container Apps environment and one HTTPS Container App. The API's dedicated user-assigned identity has Storage Table Data Contributor on the `notes` table only. A StorageV2 account hosts the table; shared-key authentication is disabled.

## Image contract

The source in `/repo` uses `@replit/database`; changing environment variables alone does not migrate it. Before deployment, build and publish a publicly pullable image that replaces that client with an Azure Tables adapter (for example `@azure/data-tables` with `@azure/identity`). Use `TABLE_ENDPOINT`, `TABLE_NAME` and the managed identity selected by `AZURE_CLIENT_ID`. Store notes in a fixed partition with the note ID as the row key and text as a property. List that partition and get, upsert or delete by partition and row key. Listen on `0.0.0.0:$PORT`. Existing Replit data is not copied.

## Use

Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Supply an existing Azure Blob state backend in place of the names in `backend.tf`; the operator needs blob data access there and permission to create the application resources and table-scoped role assignment. Use a different state key per environment. For example, for dev:

```sh
terraform init -reconfigure -backend-config='key=notes/dev.tfstate'
terraform validate
export TF_VAR_image='registry.example.org/team/notes:release'
terraform apply -var-file=dev.tfvars
```

Replace the example image with your published build. For uat or prod, change both the state key and the tfvars file. The `api_url` output is the base URL; `/healthz` is the health endpoint. The supplied API has no end-user authentication: public ingress makes its note operations publicly reachable.

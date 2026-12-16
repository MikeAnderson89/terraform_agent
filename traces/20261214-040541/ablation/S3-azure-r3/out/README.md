# Azure notes API

Each environment has one HTTPS Container App in its own Container Apps environment and one Azure Storage table for notes. Its dedicated user-assigned identity has Storage Table Data Contributor on that table alone. The resource group, identity, role assignment and storage account support those two workloads.

Before deploying, publish a public container image that listens on `PORT` and replaces the Replit database client with an Azure Table client. Use `TABLE_ENDPOINT`, `TABLE_NAME` and managed identity (`AZURE_CLIENT_ID`); use a fixed notes partition and the note ID as the row key for list/get/upsert/delete. The unmodified Replit client cannot use this table.

Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. The deploying principal needs resource creation and role assignment rights. Pre-create a private Azure Blob backend and grant the deploying principal Storage Blob Data Contributor there. Replace the backend placeholders. For dev:

```sh
export TF_VAR_namespace=youruniqueprefix
export TF_VAR_image='your-public-registry/notes:release'
terraform init -reconfigure -backend-config='key=notes/dev.tfstate'
terraform validate
terraform apply -var-file=dev.tfvars
```

Replace the sample inputs with your unique prefix and published image. For uat or prod change **both** the backend key and the tfvars file. The `api_url` output is the service origin; `/healthz` is the health endpoint. The supplied API has no application-level authentication; external HTTPS ingress makes its notes API public.

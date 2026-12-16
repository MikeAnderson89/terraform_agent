# Azure notes API

One public HTTPS Container App runs the Express API on port 8080 in its own Container Apps environment. Its dedicated user-assigned identity has Storage Table Data Contributor access only to the notes table. A Standard LRS storage account hosts the table; a resource group contains the deployment.

Supply a publicly pullable application image, preferably pinned by digest. The source uses `@replit/database`, which is not Azure Table Storage-compatible. Before building the image, replace that client with an Azure Tables client using `TABLE_ENDPOINT`, `TABLE_NAME` and managed identity (`AZURE_CLIENT_ID`). Store notes in one notes partition, use each note ID as its row key, and query that partition to list notes. The HTTP routes in the source have no authentication; do not expose sensitive notes through the unmodified routes.

Authenticate the AzureRM provider (e.g. Azure CLI plus `ARM_SUBSCRIPTION_ID`). The deployment principal needs resource creation, table management and role assignment permissions. Provide a pre-existing Azure state account/container with blob data access. Replace the backend placeholders or override them at init. In a separate working directory per environment, run e.g.:

```sh
terraform init -backend-config='storage_account_name=myexistingstateaccount' -backend-config='key=dev/notes.tfstate'
export TF_VAR_image='registry.example.org/team/notes:release'
terraform apply -var-file=dev.tfvars
```

Replace the image reference with the actual release. For UAT or production change both the state key and the tfvars file. `api_url` is the service URL; `/healthz` is the application health route.

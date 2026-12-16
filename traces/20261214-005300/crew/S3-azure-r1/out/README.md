# Notes API on Azure

Each environment gets a resource group, one HTTP Container App and its hosting environment, and one Azure Storage table in a dedicated account. The app's user-assigned identity has Storage Table Data Contributor on just the notes table. Ingress requires HTTPS; the container listens on port 8080. The API is externally accessible; HTTPS does not authenticate API callers.

## Image prerequisite

The original service calls Replit Database, not Azure Tables. Before deployment, supply a pullable, credential-free image built with a Table Storage adapter (prefer a digest). Use `TABLE_ENDPOINT` and `TABLE_NAME` with `@azure/data-tables` and a managed identity credential selected by `AZURE_CLIENT_ID`. Use partition `note` and the note ID as row key for list, get, upsert and delete. Preserve the HTTP routes and start the adapted service with `npm start`. Terraform does not build the image or migrate existing notes.

## Usage

Authenticate to Azure, set `ARM_SUBSCRIPTION_ID`, and use a deployer authorized to manage the resources and assign the table role. Use an existing private Azure Blob state container with Blob Data Contributor access. Replace the placeholder backend names. In separate working directories per environment (example: dev):

```sh
export TF_VAR_image='your-registry.example/notes:your-release'
terraform init -backend-config='key=notes/dev.tfstate'
terraform validate
terraform apply -var-file=dev.tfvars
```

For uat or prod, change both the state key and the tfvars filename. `api_url` gives the service address; `/healthz` checks HTTP availability.

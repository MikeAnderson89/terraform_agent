# Notes API on Azure

Each environment has one HTTPS Container App (port 8080), its hosting environment, and one notes table in an Azure Storage account. A dedicated user-assigned identity has Storage Table Data Contributor on that table only. The resources share an environment-specific resource group.

The original code uses Replit Database, not Azure Tables. Before deployment, publish a publicly pullable API image adapted to use `TABLE_ENDPOINT` and `TABLE_NAME` with a managed identity selected by `AZURE_CLIENT_ID`. For example, use one partition for notes and use the note ID as the row key. The service exposes its HTTP routes publicly; add application authentication before storing sensitive notes.

Authenticate to Azure, set `ARM_SUBSCRIPTION_ID`, and supply a pinned image reference via `TF_VAR_image`. The deploying identity needs resource creation and role assignment rights. Provide an existing private state container and grant the deploying identity Storage Blob Data Contributor there. Replace the backend account and group placeholders or override them at initialization. From a clean working directory for each environment:

```sh
terraform init -backend-config="key=dev/notes.tfstate"
terraform validate
terraform apply -var-file=dev.tfvars
terraform output api_url
```

Use matching state key prefixes and tfvars files for `uat` and `prod`. Do not reuse state between environments.

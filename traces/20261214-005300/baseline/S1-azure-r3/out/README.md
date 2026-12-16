# Flask web service on Azure

Each environment has one resource group, one Azure Container Apps environment, one public web app, and one user-assigned managed identity dedicated to the web app. HTTPS ingress forwards requests to Gunicorn on port 8080. Templates and stylesheets ship in the application image; no separate storage, database, background job, or identity role assignment is needed.

## Validate without Azure credentials

With Terraform 1.17.2 and access to the specified AzureRM provider, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Publish a Linux/amd64 container image with `app.py`, `templates/`, and `static/` in its working directory. Install `requirements.txt` and make `gunicorn` available on `PATH`. The image must be pullable without registry credentials. Set `TF_VAR_app_image` to its full reference, preferably pinned by digest.
2. Authenticate to Azure, for example with the Azure CLI, and set `ARM_SUBSCRIPTION_ID` to the deployment subscription. The deploying identity needs permission to manage the resources listed above. Ensure the `Microsoft.App` and `Microsoft.ManagedIdentity` resource providers are registered.
3. Use an existing Azure Storage account and private blob container for state. Replace the backend names in `backend.tf` or override them during initialization. Grant the Terraform operator blob data access to the state container; the web app does not need access.
4. Select a matching state key and variable file for every deployment. For example, initialize UAT with `terraform init -reconfigure -backend-config="key=flask/uat.tfstate"` and use `-var-file=uat.tfvars` for operations that accept input variables. Use `flask/dev.tfstate` with `dev.tfvars` and `flask/prod.tfstate` with `prod.tfvars`. Selecting a variable file alone does not switch state.
5. After deployment, `terraform output -raw web_url` returns the application's HTTPS URL.

# Flask web service on Azure

Each deployment creates a resource group, a Container Apps environment, and one public Container App with its own user-assigned managed identity. HTTPS ingress forwards requests to Gunicorn on port 8080. The service needs no Azure data access, so the identity has no role assignments. Templates and static assets ship with the application; no separate storage, database, or worker is needed.

## Validate without Azure credentials

With Terraform 1.17.2 and access to the pinned AzureRM provider package, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure a deployment

1. Build and publish a Linux/amd64 image from the application repository to an existing registry that permits anonymous pulls. Include `app.py`, `templates/`, and `static/` in the working directory and install `requirements.txt` so `gunicorn` is on `PATH`. Set `TF_VAR_web_image` to the published image reference, preferably pinned by digest.
2. Authenticate to Azure using your deployment identity and set `ARM_SUBSCRIPTION_ID` to the target subscription. The deployment identity is separate from the web service identity.
3. Use an existing state storage account and private blob container. Replace the placeholder backend names in `backend.tf` or override them with `-backend-config` arguments. The backend uses Microsoft Entra authentication; grant the deployment identity blob data access to the state container.
4. Select an environment and initialize its state before using the matching variable file. For example:

   ```sh
   env_name=dev  # dev, uat, or prod
   terraform init -reconfigure -backend-config="key=flask-web/${env_name}.tfstate"
   ```

   Use `-var-file="${env_name}.tfvars"` in the deployment workflow. Reinitialize with the matching key whenever switching environments: selecting a variable file alone does not switch state.

After deployment, `terraform output -raw web_url` returns the service URL.

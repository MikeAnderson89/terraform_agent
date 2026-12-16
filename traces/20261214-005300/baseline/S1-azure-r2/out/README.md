# Flask on Azure Container Apps

Each deployment creates a resource group, a Container Apps environment, and one public web app with its own user-assigned managed identity. HTTPS ingress forwards to Gunicorn on port 8080. The app needs no Azure role assignments, database, persistent storage, or background job.

## Validate without Azure credentials

With Terraform 1.17.2 and the AzureRM provider available, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure a deployment

1. Build a Linux container image from the application repository. Install `requirements.txt` so `gunicorn` is on `PATH`, and include `app.py`, `templates/`, and `static/` in the working directory. The Container App supplies the startup command. Publish the image where Azure can pull it anonymously, and set `TF_VAR_app_image` to its full image reference, preferably pinned by digest.
2. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID` to the target subscription. The deployment principal needs permission to create the listed resources and blob data access to the state container.
3. Replace the example backend names in `backend.tf` with an existing storage account, resource group, and private state container. This configuration does not create its own backend.
4. Select the environment and initialize its state. For example:

   ```sh
   env_name=dev
   terraform init -reconfigure -backend-config="key=flask/${env_name}.tfstate"
   ```

   In the deployment workflow, use `-var-file="${env_name}.tfvars"` for that same environment. For UAT or production, change `env_name` and reinitialize before using the matching variables file: a `.tfvars` file does not switch backends.

After deployment, `terraform output -raw web_url` returns the service URL.

# Quote service on Azure

One Container App serves the in-memory Flask application. Its HTTPS ingress forwards to Gunicorn on port 8080; `/healthz` is the readiness probe and `quote_url` points to `/quote`. Terraform creates a resource group, a Container Apps environment and a dedicated user-assigned identity with no role assignments. No database or registry is provisioned.

## Use

1. Publish a publicly pullable Linux image containing `app.py` in its working directory and Gunicorn and the application's dependencies installed. Set `TF_VAR_image` to its image reference, preferably pinned by digest.
2. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Supply an existing state storage account and private blob container; the authenticated principal needs blob data access as well as permissions to deploy the resources.
3. Replace the backend placeholders in `backend.tf`. Choose one environment (`dev`, `uat` or `prod`) and use its name for both the backend key and the variable file. For example:

   ```sh
   env_name=dev
   terraform init -reconfigure -backend-config="key=quote/${env_name}.tfstate"
   terraform validate
   terraform plan -var-file="${env_name}.tfvars" -out=quote.tfplan
   terraform apply quote.tfplan
   ```

Reinitialize with the matching key before switching environments.

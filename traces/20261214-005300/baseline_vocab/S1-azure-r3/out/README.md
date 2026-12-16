# Flask web service on Azure

The deployment command identifies one long-running HTTP service: Gunicorn serves `app:app` on port 8080. The templates and CSS ship with the Flask application; they do not need a separate frontend host.

Each deployment creates one resource group, one Container Apps environment, one Container App with HTTPS ingress, and a user-assigned managed identity dedicated to that app. The workload needs no Azure role assignments. The digest indicates no jobs, schedules, databases, application storage, queues, sign-in provider, or telemetry integration. It identifies zero runtime secrets and zero hosted models.

## Validate without Azure credentials

With Terraform 1.17.2 and the specified AzureRM provider available, run in a fresh checkout:

```sh
terraform init -backend=false
terraform validate
```

## Configure a deployment

1. Build a Linux container image with `app.py`, `templates/`, and `static/` in the application working directory. Install `requirements.txt` and ensure `gunicorn` is on `PATH`. Publish the image to an existing registry that permits anonymous pulls. Set `TF_VAR_app_image` to the image reference, preferably pinned by digest.
2. Authenticate Terraform to Azure and set `ARM_SUBSCRIPTION_ID` to the target subscription. The remote backend requires an existing storage account and private blob container; neither is application storage. Give the deployment identity blob data access to the state container and permissions to manage the application resources.
3. Initialize the backend for the chosen environment. For example, with `STATE_ACCOUNT` set to the actual storage account name and a container named `tfstate`:

   ```sh
   ENVIRONMENT=dev
   terraform init -reconfigure \
     -backend-config="storage_account_name=${STATE_ACCOUNT}" \
     -backend-config="key=flask-web/${ENVIRONMENT}.tfstate"
   ```

4. Use `-var-file="${ENVIRONMENT}.tfvars"` in the deployment workflow. For `uat` or `prod`, change `ENVIRONMENT` and reinitialize with its matching state key first. Variable files select resource names, not backend state. After deployment, `terraform output -raw web_url` returns the service URL.

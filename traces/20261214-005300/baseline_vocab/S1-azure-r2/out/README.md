# Flask on Azure Container Apps

The application needs one long-running HTTP service. Its deployment command runs Gunicorn on port 8080. Flask serves the templates and CSS from the same image; there is no separate frontend build. The digest indicates no jobs, schedules, databases, object stores, queues, runtime secrets, hosted models, identity provider, or telemetry integration.

Each environment gets a resource group, a Container Apps environment, and one Container App with a dedicated user-assigned managed identity. No Azure roles are granted to the workload. HTTPS ingress forwards traffic to Gunicorn, and `web_url` identifies the public endpoint.

## Validate without Azure credentials

With Terraform 1.17.2 and access to the specified provider, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Publish a Linux image that Azure Container Apps can pull anonymously. Include `app.py`, `templates/`, and `static/` in the image working directory, and install `requirements.txt` so `gunicorn` is on `PATH`. Provide the image reference through `TF_VAR_app_image`; prefer an immutable digest.
2. Use an existing private Azure Blob container for Terraform state. Replace the placeholder backend names in `backend.tf`. Authenticate the Terraform operator to Azure, set `ARM_SUBSCRIPTION_ID`, and ensure the operator has blob data access for state and permission to manage the workload resources.
3. Initialize with a state key specific to the intended environment. For dev:

   ```sh
   terraform init -reconfigure -backend-config="key=flask/dev.tfstate"
   ```

4. Use `-var-file=dev.tfvars` for dev deployment operations. For UAT or production, change **both** the backend key and the variable file to the matching environment. Variable files alone do not select a different state.

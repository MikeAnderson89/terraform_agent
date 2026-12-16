# Flask web service on Azure

The application needs one capability: a long-running HTTP container. Gunicorn serves `app:app` on port 8080, including the Flask templates and static assets. There is no separate frontend build. The digest indicates no jobs, schedules, databases, runtime secrets, object storage, queues, hosted models, identity-provider sign-in, or application telemetry.

Each deployment creates a resource group, a Container Apps environment, and one Container App with a dedicated user-assigned managed identity. No Azure role assignments are needed by the application. The public HTTPS endpoint routes to one running replica and is exposed as `app_url`.

## Validate without an Azure account

With Terraform 1.17.2 and access to the pinned provider package:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Build a Linux image with `app.py`, `templates/`, and `static/` in the application working directory. Install `requirements.txt` so that `gunicorn` is on `PATH`. Publish the image to an anonymously readable registry. Set `TF_VAR_app_image` to its full image reference, preferably pinned by digest.
2. Authenticate to Azure using your deployment identity and set `ARM_SUBSCRIPTION_ID` to the target subscription. The deployment identity is separate from the app's runtime identity.
3. Use an existing private Azure Blob container for Terraform state. Give the deployment identity blob data access to it. Replace the backend account and resource group placeholders in `backend.tf` with the existing names, and adjust the container name if necessary. This backend is for Terraform, not application storage.
4. Initialize the backend with a state key specific to the environment. For example, for UAT:

   ```sh
   terraform init -reconfigure -backend-config="key=flask-web/uat.tfstate"
   terraform validate
   ```

   Use `uat.tfvars` as the variable file in the corresponding deployment workflow. For dev or prod, use the matching state key and variable file (`dev.tfvars` or `prod.tfvars`). Changing the variable file alone does not change the backend state.

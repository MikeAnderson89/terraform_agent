# Quote API on Azure

Each deployment creates a resource group, a Container Apps environment, and one Container App with its own user-assigned managed identity and no role grants. HTTPS ingress forwards to Flask on port 8080; readiness uses `/healthz`. Quotes are in memory, so no database or storage is deployed for the service.

Supply a publicly pullable Linux container image with Python, Flask and `app.py` in its working directory. The app runs `python app.py`; leave `PORT` unset or set it to `8080` in the image.

Authenticate to Azure (for example with Azure CLI), set `ARM_SUBSCRIPTION_ID`, and supply `TF_VAR_image` with your published image reference. Use an existing Azure Storage state container with blob data access for the caller. Replace the placeholder backend names in `backend.tf` or override them during init. From a separate working copy for each environment, select the matching state key and variable file, for example:

```sh
terraform init -backend-config='key=quote/dev.tfstate'
terraform validate
terraform apply -var-file=dev.tfvars
```

For UAT or production, replace `dev` in both commands with `uat` or `prod`. Append `/quote` or `/healthz` to the `api_url` output to call the deployed service.

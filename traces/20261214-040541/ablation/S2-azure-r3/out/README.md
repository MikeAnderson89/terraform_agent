# Quote API on Azure

One Azure Container App serves the Flask API over HTTPS, forwarding requests to `PORT=8080`. Its resource group also contains the required Container Apps environment and a dedicated user-assigned managed identity with no role grants. No application storage is needed.

Package the application and its dependencies in a Linux container that starts the HTTP server, publish it to a publicly readable registry, and set `TF_VAR_image` to the image reference (prefer a digest). Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Configure `backend.tf` for an existing private state container to which your identity has blob data access.

From this directory, select the environment and use a matching remote state key:

```sh
env=dev  # or uat or prod
terraform init -reconfigure -backend-config="key=quotes/$env.tfstate"
terraform validate
terraform apply -var-file="$env.tfvars"
```

Append `/healthz` to the `api_url` output to check the service, or `/quote` to request a quote.

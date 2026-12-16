# Harbor Lane Bakery

One Azure Container App serves the Flask site over HTTPS and forwards requests to port 8080. Terraform also creates its resource group, Container Apps environment and dedicated user-assigned managed identity. No application storage or role assignments are needed.

Package the application (including templates, static files and Python dependencies) in a Linux container that listens on `0.0.0.0:$PORT`. Publish it to an existing publicly readable registry and set `TF_VAR_image` to the image reference, preferably pinned by digest.

Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Supply an existing private Azure Blob state container and grant the deploying identity blob data access as well as deployment permissions. Replace the backend placeholders or override them at initialization. For dev, run:

```sh
terraform init -reconfigure -backend-config="key=bakery/dev.tfstate"
terraform validate
terraform apply -var-file=dev.tfvars
terraform output -raw site_url
```

For uat or prod, change both the state key and the tfvars file to match. The `/healthz` endpoint on the resulting URL reports application health.

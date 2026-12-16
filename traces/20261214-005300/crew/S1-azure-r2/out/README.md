# Flask on Azure Container Apps

Each deployment creates a resource group, a Container Apps environment, and one HTTPS-facing Container App with its own user-assigned managed identity and no role grants. The same container serves the UI and static assets on port 8080; readiness uses `/healthz`. The `app_url` output gives the public URL.

Supply a publicly pullable Linux image of the application, preferably pinned by digest. The image must include dependencies, templates and static files, and start the server listening on `0.0.0.0:8080`.

Use Azure CLI authentication and set `ARM_SUBSCRIPTION_ID` to the target subscription. Use an existing Azure Storage backend with blob data access for your deployment identity. Replace the placeholder backend names in `backend.tf` before initialization.

```sh
env_name=dev  # dev, uat, or prod
export TF_VAR_image='REGISTRY/REPOSITORY@sha256:DIGEST'  # replace with your image
terraform init -reconfigure -backend-config="key=flask/${env_name}.tfstate"
terraform validate
terraform apply -var-file="${env_name}.tfvars"
terraform output -raw app_url
```

Reinitialize with the corresponding state key whenever switching environments. For offline validation with providers installed, use `terraform init -backend=false` in a fresh checkout, then `terraform validate`.

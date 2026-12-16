# Harbor Lane Bakery

One Azure Container App serves both the Flask pages and static assets. Public HTTPS ingress forwards to port 8080; readiness is checked at `/healthz`. Terraform creates a resource group, a Container Apps environment, and a dedicated user-assigned identity with no role grants for the app.

## Deploy

1. Publish a publicly pullable Linux container image containing `app.py`, `templates/`, `static/`, and the installed Python dependencies. Its entrypoint must serve the app on `0.0.0.0:$PORT`. Set `TF_VAR_app_image` to its image reference.
2. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Supply an existing Azure Storage backend in `backend.tf` (or override the placeholders with `-backend-config`); the deploying identity needs blob data access to its private state container.
3. Choose `ENV=dev`, `ENV=uat`, or `ENV=prod` in your shell. Use a separate backend key per environment; a tfvars file alone does not isolate state.

```sh
terraform init -reconfigure -backend-config="key=bakery/${ENV}.tfstate"
terraform validate
terraform apply -var-file="${ENV}.tfvars"
terraform output -raw site_url
```

Verify `/` and `/healthz` at the returned URL. Repeat initialization with the matching key whenever switching environments.

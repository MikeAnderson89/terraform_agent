# Flask on Azure Container Apps

Each environment has one resource group, one Container Apps environment and one HTTP Container App with its own user-assigned managed identity. No RBAC grants are needed. HTTPS ingress forwards to port 8080; readiness is checked at `/healthz`.

Supply a publicly pullable image of the application (including dependencies, templates and static assets) whose entrypoint starts the server on `0.0.0.0:8080`. Prefer an immutable image digest. This repository does not build the image or create a registry.

Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Use an existing private state container with blob data access for your identity. Replace the backend placeholders or override them with `-backend-config`. In a separate working directory per environment, initialize and validate, for example:

```sh
terraform init -backend-config='key=flask/dev.tfstate'
terraform validate
```

For deployment, select `-var-file=dev.tfvars` and set `TF_VAR_image` to the published image reference. For UAT or production, change both the state key and the variable file to match. The `url` output gives the application endpoint.

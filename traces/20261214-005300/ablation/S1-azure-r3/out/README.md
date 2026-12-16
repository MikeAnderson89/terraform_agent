# Harbor Lane Bakery on Azure

Each stage gets one Container Apps environment, one HTTPS Container App and one user-assigned identity dedicated to that app, with no role grants. The Flask site needs no database. Ingress forwards to port 8080; the readiness probe uses `/healthz`.

## Deploy

1. Publish the bakery application as a publicly pullable Linux container listening on `0.0.0.0:8080`. Set `TF_VAR_image` to its image reference (prefer an immutable digest).
2. Choose `STAGE=dev`, `uat`, or `prod`. Provide an existing resource group named `rg-harbor-bakery-$STAGE` in a Container Apps region. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID` to the target subscription.
3. Use an existing private Azure Blob state container. The deployer needs blob data access for state and permission to manage Container Apps and user-assigned identities in the target group. Set `STATE_RG`, `STATE_ACCOUNT`, and `STATE_CONTAINER` to the backend resource names.
4. Initialize with a separate state key for the selected stage, then validate and deploy from the same shell:

```sh
terraform init -reconfigure \
  -backend-config="resource_group_name=$STATE_RG" \
  -backend-config="storage_account_name=$STATE_ACCOUNT" \
  -backend-config="container_name=$STATE_CONTAINER" \
  -backend-config="key=harbor-bakery/$STAGE.tfstate"
terraform validate
terraform apply -var-file="$STAGE.tfvars"
terraform output -raw site_url
```

Repeat initialization before switching stages. Review the proposed changes before approving deployment.

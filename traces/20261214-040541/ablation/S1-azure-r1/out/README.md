# Harbor Lane Bakery on Azure

One public HTTPS Container App serves the Flask site on port 8080. Each deployment creates a resource group, Container Apps environment, and dedicated user-assigned identity with no role assignments. No application data store is needed.

Supply a published, anonymously pullable Linux image of the application (including templates, static files and Python dependencies) that starts the Flask server on `0.0.0.0:$PORT`. Prefer a digest reference. Authenticate to Azure, set `ARM_SUBSCRIPTION_ID`, and provide access to an existing remote-state storage account and its private `tfstate` container using Microsoft Entra ID.

From a separate working copy per environment, set `STAGE` to `dev`, `uat`, or `prod`, `STATE_ACCOUNT` to the backend account name and `TF_VAR_image` to the image reference (export it). Initialize and validate:

```sh
terraform init -backend-config="storage_account_name=$STATE_ACCOUNT" -backend-config="key=bakery/$STAGE.tfstate"
terraform validate
```

For deployment in the authenticated environment, use `terraform apply -var-file="$STAGE.tfvars"` and review the proposed changes before confirming. `terraform output -raw site_url` returns the stable site address; `/healthz` is the health endpoint.

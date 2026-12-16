# Quote service on Azure

One Container App serves `/quote` and `/healthz` over HTTPS, forwarding to port 8080. It has its own user-assigned identity with no role grants. Its resource group and Container Apps environment are the only supporting resources. Quotes live in memory; no database is needed.

Publish a publicly pullable Linux container image that starts the Flask service on `0.0.0.0:8080`. Set `TF_VAR_image` to its registry reference. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Use an existing Azure Storage account and private blob container for state; the deployer needs access to the state blobs and permission to create the application resources.

For dev (replace the storage placeholders):

```sh
terraform init -reconfigure \
  -backend-config='resource_group_name=STATE_RG' \
  -backend-config='storage_account_name=STATE_ACCOUNT' \
  -backend-config='container_name=STATE_CONTAINER' \
  -backend-config='key=quote/dev.tfstate'
terraform validate
terraform apply -var-file=dev.tfvars
terraform output -raw service_url
```

For UAT or production, reinitialize with the matching `uat` or `prod` state key and use the corresponding tfvars file. Never reuse one environment's state for another.

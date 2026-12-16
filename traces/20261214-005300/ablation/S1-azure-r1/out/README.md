# Harbor Lane Bakery on Azure

Each stage has one Container Apps environment and one public HTTPS Container App with a dedicated user-assigned managed identity. The Flask site needs no database or Azure role assignments.

Before deployment, provide an existing `rg-bakery-<stage>` resource group and a public container image built from the site. Its entrypoint must serve `app:app` on `0.0.0.0:8080`, including `/healthz`. Set `TF_VAR_image` to its full reference, preferably by digest.

Use Terraform 1.17 or later within 1.x. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Replace the backend placeholders with an existing state account and private blob container; the deployment principal needs blob data access as well as deployment access to the site resource group.

Example for dev:

```sh
terraform init -reconfigure -backend-config='key=bakery/dev.tfstate'
terraform validate
terraform plan -var-file=dev.tfvars -out=dev.tfplan
terraform apply dev.tfplan
terraform output -raw site_url
```

For uat or prod, substitute that stage for `dev` in both the backend key and filenames. Reinitialize before switching stages so their states remain separate.

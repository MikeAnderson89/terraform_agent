# Quote API on Azure

Each deployment creates one resource group, one Container Apps environment, and one HTTPS Container App with its own user-assigned identity. Ingress forwards to Flask on port 8080. The service needs no database, storage, or Azure role assignments.

Publish the application as an anonymously pullable Linux container image that installs the application dependencies and serves `app.py` on `0.0.0.0:$PORT`. Set `TF_VAR_image` to its image reference. Authenticate to Azure and set `ARM_SUBSCRIPTION_ID` to the target subscription. Supply existing Azure Blob backend names in place of the placeholders in `backend.tf`; the caller needs blob data access and permission to deploy the listed resources.

Select `env` as `dev`, `uat`, or `prod`. Always match the state key to the variables file:

```sh
env=dev
terraform init -reconfigure -backend-config="key=quote/${env}.tfstate"
terraform validate
terraform plan -var-file="${env}.tfvars" -out=deploy.tfplan
terraform apply deploy.tfplan
```

After deployment, `terraform output -raw quote_url` returns the HTTPS endpoint. The same host serves `/healthz`.

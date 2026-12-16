# Harbor Lane Bakery on Azure

Each environment has a resource group, a Container Apps environment and one HTTPS Container App with its own user-assigned identity. The app receives traffic on port 8080. No data store or role assignment is needed.

Supply an anonymously pullable image containing the application, its templates, static files and Python dependencies. Its entrypoint must serve HTTP on `0.0.0.0:$PORT`. Set `TF_VAR_image` to the published image reference, preferably pinned by digest.

Authenticate to Azure and set `ARM_SUBSCRIPTION_ID`. Replace the backend placeholders with an existing state account and private blob container accessible to your identity. In a separate working directory per environment, initialize with the matching state key and deploy with the corresponding variables:

```sh
env_name=dev  # dev, uat or prod
terraform init -backend-config="key=bakery/${env_name}.tfstate"
terraform validate
terraform apply -var-file="${env_name}.tfvars"
terraform output -raw site_url
```

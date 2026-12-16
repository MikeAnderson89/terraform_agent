# Quote API on Azure

Each deployment creates one Container Apps environment, one Flask Container App and one identity dedicated to that app. Only the API has external ingress; it serves `/quote` over HTTPS and uses `/healthz` for readiness. No database or role assignment is created.

1. Provide an existing resource group named `rg-quote-dev`, `rg-quote-uat` or `rg-quote-prod`. Its location must support Container Apps.
2. Publish an anonymously pullable image containing `app.py` and the installed dependencies from `requirements.txt`. The working directory must support importing `app:app`; Terraform starts Gunicorn on port 8080.
3. Authenticate to Azure (for example, with Azure CLI) and set `ARM_SUBSCRIPTION_ID`. The deploying principal needs deployment access and blob data access to the existing state container. Replace the placeholder backend names in `backend.tf`.
4. In a separate checkout per stage, initialize and review the deployment. For example, after setting `TF_VAR_container_image` to your published image reference:

   ```sh
   stage=dev
   terraform init -backend-config="key=quote/${stage}.tfstate"
   terraform validate
   terraform plan -var-file="${stage}.tfvars" -out=quote.tfplan
   ```

   After approval, deploy with `terraform apply quote.tfplan` and read `terraform output -raw quote_url`. Keep the state key and variable file paired when selecting `uat` or `prod`.

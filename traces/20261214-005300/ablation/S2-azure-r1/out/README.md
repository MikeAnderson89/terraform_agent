# Quote API on Azure

Each stage has one Container App, one Container Apps environment and one user-assigned identity dedicated to the API. The app exposes `/quote` and `/healthz` over HTTPS. Quotes live in the image; no database or role assignments are created.

## Deploy

1. Publish a publicly pullable image containing `app.py` and its Python dependencies. Set its startup command to `gunicorn --bind 0.0.0.0:8080 app:app`.
2. Use an existing resource group named `rg-quote-dev`, `rg-quote-uat` or `rg-quote-prod` in a region supporting Container Apps. Replace the backend placeholders with an existing state storage account and private container.
3. Authenticate to Azure (for example, with `az login`), set `ARM_SUBSCRIPTION_ID`, and use a principal with deployment access to the target group and blob data access to the state container. Set `TF_VAR_image` to the published image reference.
4. Select one stage for both the backend key and the variable file:

   ```sh
   stage=dev
   terraform init -reconfigure -backend-config="key=quote/$stage.tfstate"
   terraform validate
   terraform apply -var-file="$stage.tfvars"
   terraform output -raw quote_url
   ```

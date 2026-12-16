# Bakery web service

One Cloud Run service serves the Flask page, static assets, and `/healthz` on port 8080. It uses `/healthz` for its startup probe and runs as a dedicated service account with no role grants. This configuration does not grant anonymous invocation or create storage.

Use a separate project per environment. Enable the Cloud Run and IAM APIs, authenticate Terraform using Application Default Credentials, and supply an existing image that starts the app and includes its dependencies, templates, and static files. Ensure Cloud Run can pull it. Replace the example project IDs in the tfvars files.

For dev (substitute `uat` or `prod` in both the state prefix and var-file for other environments), set `STATE_BUCKET` to an existing access-controlled GCS bucket and `TF_VAR_image` to the image reference, preferably pinned by digest. From the repository root:

```sh
terraform init -reconfigure -backend-config="bucket=$STATE_BUCKET" -backend-config="prefix=bakery-web/dev"
terraform validate
terraform plan -var-file=dev.tfvars -out=bakery.tfplan
terraform apply bakery.tfplan
```

The `service_url` output identifies the endpoint. Callers need Cloud Run invocation permission and an identity token for the service URL.

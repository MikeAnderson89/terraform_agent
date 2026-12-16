# Flask web service on Google Cloud

This configuration creates one Cloud Run service and one dedicated runtime service account per environment. Gunicorn serves `app:app` on port 8080. Flask serves the templates and CSS from the same container; there is no separate frontend build. The digest indicates no jobs, schedules, databases, runtime secrets, application buckets, queues, hosted models, identity provider, or application telemetry integration.

The service has an HTTPS endpoint but does not grant anonymous invocation. Callers need Cloud Run invocation permission and a valid identity token. The runtime account receives no project roles or keys.

## Prepare an environment

1. Use an existing Google Cloud project with billing and the Cloud Run and IAM APIs enabled. Configure Application Default Credentials for an identity allowed to deploy Cloud Run, create and act as the runtime service account, and access the Terraform state.
2. Build and publish a Linux image to an existing registry accessible to Cloud Run. Install `requirements.txt`, include `app.py`, `templates/`, and `static/`, and set the working directory so Gunicorn can import `app`. Replace the sample project ID and image reference in the selected `.tfvars` file; prefer an immutable image digest for deployment.
3. Use an existing private GCS state bucket with uniform bucket-level access and public access prevention. The backend bucket is for Terraform state, not application storage.

## Initialize and validate

For validation without connecting to the state bucket, use a fresh working directory with `terraform init -backend=false`, then `terraform validate`.

For a deployment, initialize the real backend with a distinct state prefix per environment. For example, after setting `STATE_BUCKET` to the existing bucket name:

```sh
terraform init -reconfigure \
  -backend-config="bucket=${STATE_BUCKET}" \
  -backend-config="prefix=flask-web/dev"
terraform validate
```

Use `-var-file=dev.tfvars` in the deployment workflow for this prefix. For UAT or production, change both the prefix suffix and the variable file to `uat` or `prod`. The variable file alone does not switch state. After deployment, `terraform output -raw service_url` returns the service endpoint.

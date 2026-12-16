# Flask on Cloud Run

This configuration creates one Cloud Run HTTP service and one dedicated, keyless runtime service account per environment. Gunicorn serves `app:app` on port 8080. Flask serves the templates and CSS from the same image; there is no separate frontend deployment. The digest indicates no jobs, data stores, runtime secrets, queues, hosted models, application sign-in provider, or application telemetry integration.

The service accepts external HTTPS traffic, but Cloud Run IAM controls invocation. This configuration grants neither anonymous invocation nor project roles to the runtime account.

## Prerequisites

- Use a billing-enabled project with the Cloud Run and IAM APIs enabled. Supply Application Default Credentials for a deployer allowed to manage the service and account and act as the runtime account.
- Publish a Cloud Run-compatible image to a registry accessible to Cloud Run. Include `app.py`, `templates/`, and `static/` in the application working directory, and install `requirements.txt` so `gunicorn` is on `PATH`.
- Replace the example project and image references in the environment files. Prefer an immutable image digest for repeatable releases.
- For deployment, use an existing private GCS state bucket with uniform bucket-level access, public access prevention, versioning, and access restricted to the appropriate Terraform operators. The backend bucket is not application storage.

## Validate without cloud credentials

From a clean checkout with the pinned provider available:

```sh
terraform init -backend=false
terraform validate
```

## Deploy in an authorized environment

Set `STATE_BUCKET` to the existing backend bucket name. Use a distinct state prefix per environment; changing only the variable file does not switch state.

```sh
ENV=dev
terraform init -reconfigure \
  -backend-config="bucket=${STATE_BUCKET}" \
  -backend-config="prefix=apps/flask-web/${ENV}"
terraform apply -var-file="${ENV}.tfvars"
terraform output -raw service_url
```

For UAT or production, change `ENV` and repeat initialization before deployment. To test the service, use a caller with `run.routes.invoke` permission and send a Google-signed ID token for the service URL in the HTTP `Authorization: Bearer` header.

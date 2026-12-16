# Flask on Cloud Run

This configuration creates one Cloud Run service and its dedicated runtime service account. Gunicorn serves `app:app` on port 8080. The templates and stylesheet ship in the image; the application needs no separate storage or database.

The service accepts external HTTPS traffic, but Cloud Run checks invoker permissions. This configuration grants neither anonymous access nor project roles to the runtime account.

## Prepare an environment

- Use a separate existing Google Cloud project for each environment, with billing and the Cloud Run and IAM APIs enabled.
- Publish a container image that includes `app.py`, `templates/`, `static/`, and the installed dependencies from `requirements.txt`. Its working directory must allow `app:app` to be imported, and `gunicorn` must be on `PATH`. Ensure Cloud Run can pull the image.
- Replace the example project ID and image in the corresponding `.tfvars` file. Prefer an immutable image digest for releases.
- For remote state, use an existing, access-controlled GCS bucket with uniform bucket-level access and public access prevention. Authenticate using Application Default Credentials outside the repository. The deploying identity needs access to its state and permission to create the service account, act as it, and deploy Cloud Run services.

## Validate without cloud credentials

With Terraform 1.17.2 and the required provider available, run:

```sh
terraform init -backend=false
terraform validate
```

## Initialize remote state

For an authorized deployment, initialize with the actual bucket and a distinct prefix for the selected environment. For example:

```sh
terraform init -reconfigure \
  -backend-config="bucket=YOUR_STATE_BUCKET" \
  -backend-config="prefix=flask-web/dev"
```

Use `-var-file=dev.tfvars` for operations targeting that state. For UAT or production, change **both** the backend prefix and the variable file; selecting a variable file alone does not isolate state. After deployment, `terraform output -raw service_url` returns the endpoint. Call it with a Google-signed ID token for that URL from a principal authorized to invoke the service.

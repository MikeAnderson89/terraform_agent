# Flask web service on Cloud Run

This configuration creates one Cloud Run service and its dedicated runtime service account per environment. Gunicorn serves the Flask application on port 8080, including its templates and static files. The service accepts external HTTPS traffic, but callers need Cloud Run invocation permission and an identity token. The configuration grants no IAM roles and creates no service account keys.

## Prerequisites

- Use a separate Google Cloud project per environment with billing active and the Cloud Run and IAM APIs enabled.
- Publish a Cloud Run-compatible image to a registry accessible to Cloud Run. Include `app.py`, `templates/`, and `static/` in the image's working directory and install `requirements.txt` so `gunicorn` is on `PATH`. Replace the project ID and image reference in each environment's `.tfvars` file; prefer an immutable image digest for releases.
- For remote state, use an existing GCS bucket with restricted IAM, uniform bucket-level access, public access prevention, and versioning. Authenticate through Application Default Credentials rather than storing credentials in this repository. The deployment identity needs access to the state objects, permission to create and attach the service account, and permission to deploy the image to Cloud Run.

## Validate without cloud credentials

From a fresh checkout with access to the specified provider package:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

Initialize the real backend before deployment. For example, for development:

```sh
terraform init -reconfigure \
  -backend-config="bucket=YOUR_STATE_BUCKET" \
  -backend-config="prefix=flask-web/dev"
```

Use `dev.tfvars` as the deployment workflow's `-var-file=dev.tfvars` argument. For UAT or production, use the matching `uat` or `prod` backend prefix and variable file. Changing the variable file alone does not switch state.

After deployment, an authorized caller can test the endpoint with the authenticated Cloud Run proxy:

```sh
gcloud run services proxy flask-web --project=YOUR_PROJECT_ID --region=us-central1
```

Open the local URL printed by the proxy.

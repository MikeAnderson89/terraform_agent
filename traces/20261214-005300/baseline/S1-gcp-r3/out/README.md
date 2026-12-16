# Flask web service on Cloud Run

This configuration creates one Cloud Run service and its dedicated runtime service account per environment. Gunicorn serves `app:app` on port 8080. The HTTPS endpoint accepts external traffic, but Cloud Run checks invoker permissions. The configuration grants no IAM roles; the application does not need Google Cloud permissions to serve its templates and static files.

## Validate without cloud credentials

With Terraform 1.17.2 and the Google provider available, run:

```sh
terraform init -backend=false
terraform validate
```

## Configure an environment

1. Use a separate Google Cloud project for each environment, with billing and the Cloud Run and IAM APIs enabled.
2. Publish the application image to a registry accessible to Cloud Run. Include `app.py`, `templates/`, `static/`, and the dependencies from `requirements.txt`. Gunicorn must be on `PATH` and `app` importable from the image's working directory.
3. Replace the example project and image in the corresponding `.tfvars` file. Prefer an immutable image digest for releases.
4. Supply Google Application Default Credentials outside this repository. The deployment identity needs access to the existing GCS state bucket and permission to create the service account, act as it, and deploy the service.
5. Initialize the remote backend with a distinct state prefix for each environment. For example, for development:

   ```sh
   terraform init -reconfigure \
     -backend-config="bucket=YOUR_EXISTING_STATE_BUCKET" \
     -backend-config="prefix=flask-web/dev"
   ```

   Use `dev.tfvars` via `-var-file=dev.tfvars` in the deployment workflow. For UAT or production, change **both** the state prefix and the variable file; a variable file alone does not isolate state.

After deployment, `terraform output -raw service_url` returns the endpoint. Callers need an identity token for that URL and `run.routes.invoke` permission, such as an existing Cloud Run Invoker grant.

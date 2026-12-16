# Flask web service on Google Cloud

This configuration creates one Cloud Run service and one dedicated, keyless runtime service account per deployment. Gunicorn serves `app:app` on port 8080. Flask serves the templates and CSS from the same container, so there is no separate frontend deployment. The digest indicates no other workload or managed application dependency, including no runtime secrets or hosted models.

The HTTPS endpoint accepts external network traffic, but Cloud Run still checks invoker IAM permissions. The configuration grants neither anonymous access nor project roles to the runtime account.

## Setup

1. Select an existing billing-enabled Google Cloud project with the IAM and Cloud Run APIs enabled. Supply Application Default Credentials for a deployer authorized to manage the service and its account, act as that account, and access the remote state.
2. Publish a Linux container image accessible to Cloud Run. Install `requirements.txt`, include `app.py`, `templates/`, and `static/`, and set the working directory so Gunicorn can import `app`. Replace the example project ID and image in the chosen environment's tfvars file. Prefer an image digest for reproducible releases.
3. Use an existing private GCS state bucket with uniform bucket-level access and public access prevention. Keep each environment's state separate. For example, from a dedicated dev checkout, initialize with the real bucket name and a dev-specific prefix:

   ```sh
   terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=flask-web/dev"
   terraform validate
   ```

4. For deployment, use the matching `-var-file=dev.tfvars` in your Terraform deployment workflow. For UAT and production, use separate checkouts or working directories, replacing `dev` in both the state prefix and the variable filename. Selecting a tfvars file alone does not isolate state.

After deployment, `terraform output -raw service_url` returns the endpoint. To test it, use an identity with `run.routes.invoke` and send a Google-signed identity token whose audience is the service URL.

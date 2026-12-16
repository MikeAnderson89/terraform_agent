# Harbor Lane Bakery

Each environment gets one Cloud Run v2 service for the Flask site and one dedicated, keyless runtime service account. The site has no database. This configuration grants no IAM roles or anonymous access.

## Setup

1. Use a separate project per environment. Enable the Cloud Run and IAM APIs. Supply a published application image that the Cloud Run service agent can pull. The app must listen on port 8080 and serve `/healthz`.
2. Set `project_id` and `image` in the matching `.tfvars` file; the supplied values are examples. Prefer an image digest for releases.
3. Configure Application Default Credentials for a deployer with permission to manage the resources and act as the runtime identity. Use an existing access-controlled GCS state bucket with versioning enabled.
4. From a separate working copy per environment, initialize a distinct state prefix and validate. For dev:

   ```sh
   terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=harbor-lane/site/dev"
   terraform validate
   ```

   For a deployment review, use `terraform plan -var-file=dev.tfvars`. For UAT or production, change both the state prefix suffix and the variable file to `uat` or `prod`. Variable files alone do not isolate state.

Authorized callers can use `service_uri`; `runtime_identity` identifies the account the container runs as.

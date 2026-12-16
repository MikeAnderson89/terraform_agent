# Harbor Lane site

Each environment gets one IAM-protected Cloud Run service and its own runtime service account, with no added IAM grants. Cloud Run supplies `PORT=8080` and checks `/healthz` on startup.

Use a separate project per environment with the Cloud Run and IAM APIs enabled. Publish a container that includes the Flask app, dependencies, templates and static files and starts the HTTP server. Ensure Cloud Run can pull it. Replace the example project and image in the selected tfvars file; prefer an image digest for deployments.

Use Application Default Credentials with deployment and state access. Point `backend.tf` at an existing protected GCS state bucket. In a separate working copy per environment, initialize with a distinct state prefix, then validate and deploy. For dev:

```sh
terraform init -backend-config='prefix=harbor-lane/dev'
terraform validate
terraform apply -var-file=dev.tfvars
```

For uat or prod, change both the prefix and tfvars filename. Access `service_uri` with a Google ID token from an authorized invoker; no public access is granted here.

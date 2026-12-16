# Quote API on Google Cloud Run

Each environment has one internal, authenticated Cloud Run service and one dedicated runtime service account with no project roles. The container serves `/quote` on port 8080; Cloud Run checks `/healthz` at startup. Quotes live in memory, so no database or storage resource is needed.

Use a separate project per environment. Enable the Cloud Run and IAM APIs, publish the app image somewhere Cloud Run can pull it, and replace the example project and image in the corresponding `.tfvars` file. Prefer an image digest for reproducible releases. Configure Application Default Credentials for a deployer authorized to manage the resources and use the runtime identity.

Use an existing access-controlled GCS state bucket. From a separate working copy per environment, initialize with a distinct prefix, for example:

```sh
terraform init -backend-config="bucket=YOUR_STATE_BUCKET" -backend-config="prefix=quote-api/dev"
terraform validate
```

For a reviewed deployment, select the matching variable file with `-var-file=dev.tfvars`. Substitute `uat` or `prod` in both the prefix and file name for other environments. Call the `service_uri` output from an allowed internal source using an identity with Cloud Run Invoker access and an ID token for the service URI. This configuration grants no invoker access.

# Harbor Lane Bakery

One Cloud Run v2 service runs the Flask HTTP container on port 8080. Its dedicated service account has no project role grants. The service accepts internal ingress only and requires an authorized invoker. No storage or database is provisioned.

Use a separate project and GCS state bucket for each environment. Enable the Cloud Run and IAM APIs, publish the application image to a registry accessible to Cloud Run, and replace the sample project and image in the matching tfvars file. The image must start the site listening on `0.0.0.0:$PORT`.

Authenticate with Application Default Credentials that can manage the service and its account, attach the account, and access the state bucket. For dev, initialize and validate with:

```sh
terraform init -reconfigure -backend-config="bucket=YOUR_DEV_STATE_BUCKET"
terraform validate
```

In your deployment workflow use `-var-file=dev.tfvars`. For uat or prod, reinitialize with that environment's bucket and use its matching tfvars file; switching tfvars alone does not switch state.

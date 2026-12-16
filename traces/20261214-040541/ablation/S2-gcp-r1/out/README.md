# Quote API on Cloud Run

One Cloud Run service runs the Flask API as a dedicated, keyless service account with no project role grants. Cloud Run sets `PORT` to 8080. Internal ingress and the default invoker IAM check restrict `/quote` and `/healthz` to authorized internal callers.

Use a separate project per environment with Cloud Run and IAM APIs enabled. Publish the app image first and update the project and image in the matching tfvars file. Prefer an immutable image digest for releases. Configure Application Default Credentials and replace the backend bucket placeholder with an existing access-controlled GCS state bucket.

Initialize with `terraform init`. Create a workspace per environment once (for example, `terraform workspace new dev`). For development, select it with `terraform workspace select dev`, then deploy with `terraform apply -var-file=dev.tfvars`. Pair the uat and prod workspaces with their respective tfvars files in the same way.

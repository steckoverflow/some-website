# One-time GCP bootstrap

Run these commands once as a human with the GCP project owner role. The normal deployment still happens in the single `deploy.yml` workflow after bootstrap.

Replace every placeholder before running the block.

```bash
export GCP_PROJECT_ID="replace-with-project-id"
export GITHUB_OWNER="replace-with-github-owner"
export GITHUB_REPO="replace-with-github-repository"
export TF_STATE_BUCKET="${GCP_PROJECT_ID}-terraform-state"
export DEPLOY_SA_NAME="some-website-deploy"
export DEPLOY_SA="${DEPLOY_SA_NAME}@${GCP_PROJECT_ID}.iam.gserviceaccount.com"
export WIF_POOL="github-actions"
export WIF_PROVIDER="github"
export GCP_REGION="europe-north1"

gcloud config set project "$GCP_PROJECT_ID"
gcloud services enable \
  cloudresourcemanager.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  serviceusage.googleapis.com \
  sts.googleapis.com

gcloud storage buckets create "gs://${TF_STATE_BUCKET}" \
  --location="$GCP_REGION" \
  --uniform-bucket-level-access
gcloud storage buckets update "gs://${TF_STATE_BUCKET}" --versioning

gcloud iam service-accounts create "$DEPLOY_SA_NAME" \
  --display-name="Some Website Terraform deploy"

for role in \
  roles/serviceusage.serviceUsageAdmin \
  roles/run.admin \
  roles/artifactregistry.admin \
  roles/iam.serviceAccountAdmin \
  roles/iam.serviceAccountUser \
  roles/datastore.owner \
  roles/secretmanager.admin \
  roles/resourcemanager.projectIamAdmin; do
  gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:${DEPLOY_SA}" \
    --role="$role"
done

gcloud storage buckets add-iam-policy-binding "gs://${TF_STATE_BUCKET}" \
  --member="serviceAccount:${DEPLOY_SA}" \
  --role="roles/storage.objectAdmin"
gcloud storage buckets add-iam-policy-binding "gs://${TF_STATE_BUCKET}" \
  --member="serviceAccount:${DEPLOY_SA}" \
  --role="roles/storage.legacyBucketReader"

gcloud iam workload-identity-pools create "$WIF_POOL" \
  --location="global" \
  --display-name="GitHub Actions"

gcloud iam workload-identity-pools providers create-oidc "$WIF_PROVIDER" \
  --location="global" \
  --workload-identity-pool="$WIF_POOL" \
  --issuer-uri="https://token.actions.githubusercontent.com" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" \
  --attribute-condition="assertion.repository == '${GITHUB_OWNER}/${GITHUB_REPO}'"

PROJECT_NUMBER="$(gcloud projects describe "$GCP_PROJECT_ID" --format='value(projectNumber)')"
WIF_PROVIDER_NAME="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${WIF_POOL}/providers/${WIF_PROVIDER}"

gcloud iam service-accounts add-iam-policy-binding "$DEPLOY_SA" \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${WIF_POOL}/attribute.repository/${GITHUB_OWNER}/${GITHUB_REPO}"
```

## Create Terraform-managed prerequisites

The deploy workflow needs the Artifact Registry repository and auth secret to exist before it can build and deploy the first revision. From the repository root, run:

```bash
cd infra
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply \
  -var="project_id=${GCP_PROJECT_ID}" \
  -var="region=${GCP_REGION}" \
  -var="image_tag=bootstrap" \
  -target='google_project_service.required' \
  -target='google_artifact_registry_repository.images' \
  -target='google_secret_manager_secret.basic_auth' \
  -target='google_firestore_database.messages'
cd ..
```

The targets enable the APIs and create the stateful prerequisites. The full workflow creates the Cloud Run services and TTL policy later. Creating the Firestore database during bootstrap ensures its state is recorded before the first deployment.

If an earlier deployment already created the `messages` database but failed before recording it in state, the workflow will import that exact database automatically before planning. It never adopts the `(default)` database.

## Set the Basic Auth secret

Enter a shared demo login without putting it in a command history entry:

```bash
read -r -p "Demo username: " BASIC_AUTH_USER
read -r -s -p "Demo password: " BASIC_AUTH_PASSWORD; echo
printf '%s:%s' "$BASIC_AUTH_USER" "$BASIC_AUTH_PASSWORD" \
  | gcloud secrets versions add some-website-basic-auth --data-file=-
unset BASIC_AUTH_USER BASIC_AUTH_PASSWORD
```

Rotate the credential later with another `gcloud secrets versions add` command. Cloud Run reads `latest` on new revisions; redeploy after rotation.

## Configure GitHub repository variables

Create an optional GitHub `production` environment, then add these repository or environment variables:

| Name | Value |
| --- | --- |
| `GCP_PROJECT_ID` | `$GCP_PROJECT_ID` |
| `GCP_REGION` | `$GCP_REGION` |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | `$WIF_PROVIDER_NAME` |
| `GCP_DEPLOY_SERVICE_ACCOUNT` | `$DEPLOY_SA` |
| `TF_STATE_BUCKET` | `$TF_STATE_BUCKET` |

Push to `main`, or start **Build and deploy** manually. Terraform creates the named `messages` Firestore database and both Cloud Run services.

Firestore database deletion protection is enabled and Terraform abandonment is configured. Do not run a broad resource-destruction command against this project.

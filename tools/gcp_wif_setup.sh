#!/usr/bin/env bash
# One-off setup: a service account for the round resolver, and Workload Identity
# Federation so GitHub Actions can act as it with no long-lived key.
# Run once from Cloud Shell, signed in as the project owner. Idempotent.
set -euo pipefail
P=egyptian-league-7a6c4
REPO=momo7amed94/egyptian-league-game
SA=resolver@$P.iam.gserviceaccount.com
N=$(gcloud projects describe "$P" --format='value(projectNumber)')

gcloud services enable iam.googleapis.com sts.googleapis.com iamcredentials.googleapis.com --project="$P" --quiet

gcloud iam service-accounts create resolver --project="$P" --display-name="League resolver" --quiet || true

gcloud projects add-iam-policy-binding "$P" \
  --member="serviceAccount:$SA" --role="roles/datastore.user" --quiet >/dev/null

gcloud iam workload-identity-pools create github --project="$P" --location=global \
  --display-name="GitHub Actions" --quiet || true

gcloud iam workload-identity-pools providers create-oidc github-provider --project="$P" \
  --location=global --workload-identity-pool=github --display-name="GitHub OIDC" \
  --issuer-uri="https://token.actions.githubusercontent.com" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition="assertion.repository=='$REPO'" --quiet || true

gcloud iam service-accounts add-iam-policy-binding "$SA" --project="$P" \
  --role="roles/iam.workloadIdentityUser" --quiet \
  --member="principalSet://iam.googleapis.com/projects/$N/locations/global/workloadIdentityPools/github/attribute.repository/$REPO" >/dev/null

echo "PROJECT_NUMBER=$N"
echo "PROVIDER=projects/$N/locations/global/workloadIdentityPools/github/providers/github-provider"
echo "SERVICE_ACCOUNT=$SA"
echo DONE_OK

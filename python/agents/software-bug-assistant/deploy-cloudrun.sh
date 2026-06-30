#!/bin/bash
# =============================================================================
# Software Bug Assistant — Cloud Run Deploy Script
# =============================================================================
# Run from the software-bug-assistant directory: bash deploy-cloudrun.sh
# REQUIRED: fill in .env (GITHUB_PERSONAL_ACCESS_TOKEN and MCP_TOOLBOX_URL)
#           before running. Deploy MCP Toolbox first to get MCP_TOOLBOX_URL.
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [[ ! -f .env ]]; then
  echo "ERROR: .env not found." >&2
  exit 1
fi
set -a; source .env; set +a

: "${GOOGLE_CLOUD_PROJECT:?Set GOOGLE_CLOUD_PROJECT in .env}"
: "${GOOGLE_CLOUD_LOCATION:?Set GOOGLE_CLOUD_LOCATION in .env}"
: "${GITHUB_PERSONAL_ACCESS_TOKEN:?Set GITHUB_PERSONAL_ACCESS_TOKEN in .env}"
: "${MCP_TOOLBOX_URL:?Set MCP_TOOLBOX_URL in .env — deploy MCP Toolbox first}"
: "${TRUCLAW_GCS_BUCKET:?Set TRUCLAW_GCS_BUCKET in .env}"
: "${TRUKYC_RELAY_URL:?Set TRUKYC_RELAY_URL in .env}"
: "${GOOGLE_API_KEY:?Set GOOGLE_API_KEY in .env}"

PROJECT_ID="${GOOGLE_CLOUD_PROJECT}"
REGION="${GOOGLE_CLOUD_LOCATION}"
SERVICE_NAME="software-bug-assistant"

echo "================================================"
echo "  Deploying Software Bug Assistant to Cloud Run"
echo "  Project : ${PROJECT_ID}"
echo "  Region  : ${REGION}"
echo "  Service : ${SERVICE_NAME}"
echo "================================================"

echo "Enabling required APIs..."
gcloud services enable run.googleapis.com artifactregistry.googleapis.com \
  cloudbuild.googleapis.com aiplatform.googleapis.com sqladmin.googleapis.com \
  secretmanager.googleapis.com \
  --project="${PROJECT_ID}"

echo "Deploying ${SERVICE_NAME}..."
gcloud run deploy "${SERVICE_NAME}" \
  --source . \
  --region "${REGION}" \
  --allow-unauthenticated \
  --port 8080 \
  --project="${PROJECT_ID}" \
  --timeout=3600 \
  --min-instances=1 \
  --memory=2Gi \
  --no-cpu-throttling \
  --set-env-vars="\
GOOGLE_GENAI_USE_VERTEXAI=1,\
GOOGLE_CLOUD_PROJECT=${PROJECT_ID},\
GOOGLE_CLOUD_LOCATION=${REGION},\
GITHUB_PERSONAL_ACCESS_TOKEN=${GITHUB_PERSONAL_ACCESS_TOKEN},\
MCP_TOOLBOX_URL=${MCP_TOOLBOX_URL},\
TRUCLAW_GCS_BUCKET=${TRUCLAW_GCS_BUCKET},\
TRUCLAW_STATE_DIR=/tmp/.truclaw,\
TRUKYC_RELAY_URL=${TRUKYC_RELAY_URL},\
GOOGLE_API_KEY=${GOOGLE_API_KEY}"

SERVICE_URL=$(gcloud run services describe "${SERVICE_NAME}" \
  --region "${REGION}" \
  --project "${PROJECT_ID}" \
  --format="value(status.url)")

echo ""
echo "Deployed: ${SERVICE_URL}"
echo "Dev UI:   ${SERVICE_URL}/dev-ui/"
echo ""
PROJECT_NUMBER=$(gcloud projects describe "${PROJECT_ID}" --format="value(projectNumber)")
SA="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"
echo "Post-deploy IAM grants:"
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/storage.objectAdmin\""
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/aiplatform.user\""
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/cloudsql.client\""

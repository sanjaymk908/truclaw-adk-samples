#!/bin/bash
# =============================================================================
# Supply Chain Agent — Cloud Run Deploy Script
# =============================================================================
# Follows the same pattern as medical-pre-authorization.
# Run from the supply-chain directory: bash deploy-cloudrun.sh
#
# REQUIRED: fill in .env before running.
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Load .env
if [[ ! -f .env ]]; then
  echo "ERROR: .env not found. Copy .env.example to .env and fill in values." >&2
  exit 1
fi
set -a; source .env; set +a

# Required vars
: "${GOOGLE_CLOUD_PROJECT:?Set GOOGLE_CLOUD_PROJECT in .env}"
: "${GOOGLE_CLOUD_LOCATION:?Set GOOGLE_CLOUD_LOCATION in .env}"
: "${GEMINI_MODEL_NAME:?Set GEMINI_MODEL_NAME in .env}"
: "${BIGQUERY_DATASET_ID:?Set BIGQUERY_DATASET_ID in .env}"
: "${BIGQUERY_TABLE_ID:?Set BIGQUERY_TABLE_ID in .env}"
: "${TRUCLAW_GCS_BUCKET:?Set TRUCLAW_GCS_BUCKET in .env}"

PROJECT_ID="${GOOGLE_CLOUD_PROJECT}"
REGION="${GOOGLE_CLOUD_LOCATION}"
SERVICE_NAME="supply-chain"

echo "================================================"
echo "  Deploying Supply Chain Agent to Cloud Run"
echo "  Project : ${PROJECT_ID}"
echo "  Region  : ${REGION}"
echo "  Service : ${SERVICE_NAME}"
echo "================================================"

echo "Enabling required GCP APIs..."
gcloud services enable run.googleapis.com artifactregistry.googleapis.com \
  cloudbuild.googleapis.com aiplatform.googleapis.com bigquery.googleapis.com \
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
  --memory=4Gi \
  --no-cpu-throttling \
  --set-env-vars="\
GOOGLE_GENAI_USE_VERTEXAI=1,\
GOOGLE_CLOUD_PROJECT=${PROJECT_ID},\
GOOGLE_CLOUD_LOCATION=${REGION},\
GOOGLE_CLOUD_STORAGE_BUCKET=${GOOGLE_CLOUD_STORAGE_BUCKET:-${TRUCLAW_GCS_BUCKET}},\
GEMINI_MODEL_NAME=${GEMINI_MODEL_NAME},\
GEMINI_MODEL_TEMPERATURE=${GEMINI_MODEL_TEMPERATURE:-0.3},\
GEMINI_MODEL_TOP_P=${GEMINI_MODEL_TOP_P:-0.95},\
GEMINI_MODEL_INCLUDE_THOUGHTS=${GEMINI_MODEL_INCLUDE_THOUGHTS:-False},\
GEMINI_MODEL_THINKING_LEVEL=${GEMINI_MODEL_THINKING_LEVEL:-LOW},\
GEMINI_MODEL_THINKING_BUDGET=${GEMINI_MODEL_THINKING_BUDGET:--1},\
BIGQUERY_DATASET_ID=${BIGQUERY_DATASET_ID},\
BIGQUERY_TABLE_ID=${BIGQUERY_TABLE_ID},\
TRUCLAW_GCS_BUCKET=${TRUCLAW_GCS_BUCKET},\
TRUCLAW_STATE_DIR=/tmp/.truclaw"

SERVICE_URL=$(gcloud run services describe "${SERVICE_NAME}" \
  --region "${REGION}" \
  --project "${PROJECT_ID}" \
  --format="value(status.url)")

echo ""
echo "Deployed: ${SERVICE_URL}"
echo "Dev UI:   ${SERVICE_URL}/dev-ui/"
echo ""
echo "Post-deploy: grant the Cloud Run service account BigQuery + Vertex AI access:"
PROJECT_NUMBER=$(gcloud projects describe "${PROJECT_ID}" --format="value(projectNumber)")
SA="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/bigquery.user\""
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/bigquery.dataViewer\""
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/aiplatform.user\""
echo "  gcloud projects add-iam-policy-binding ${PROJECT_ID} \\"
echo "    --member=\"serviceAccount:${SA}\" --role=\"roles/storage.objectAdmin\""

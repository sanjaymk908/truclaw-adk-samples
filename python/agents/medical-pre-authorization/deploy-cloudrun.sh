#!/bin/bash
# =============================================================================
# Medical Pre-Authorization Agent — Cloud Run Deploy Script
# =============================================================================
# Deploys the agent to Google Cloud Run using adk web as the server.
#
# REQUIRED env vars (set before running or edit below):
#   GOOGLE_CLOUD_PROJECT      GCP project ID
#   GOOGLE_CLOUD_LOCATION     GCP region (e.g. us-central1)
#   REPORT_STORAGE_BUCKET     GCS bucket name for PDF reports (no gs:// prefix)
#
# USAGE:
#   chmod +x deploy-cloudrun.sh
#   ./deploy-cloudrun.sh
#
# To add TruClaw later, uncomment the TRUCLAW block in the Dockerfile
# and set TRUKYC_RELAY_URL + TRUCLAW_GCS_BUCKET below.
# =============================================================================
set -e

# ── customization ─────────────────────────────────────────────────────────────
PROJECT_ID="${GOOGLE_CLOUD_PROJECT:-truclaw-chat-prod}"
REGION="${GOOGLE_CLOUD_LOCATION:-us-central1}"
SERVICE_NAME="medical-pre-auth"
REPORT_BUCKET="${REPORT_STORAGE_BUCKET:-trusources-adk-medical}"
# ─────────────────────────────────────────────────────────────────────────────

echo "Enabling required GCP APIs..."
gcloud services enable run.googleapis.com artifactregistry.googleapis.com \
  cloudbuild.googleapis.com aiplatform.googleapis.com \
  --project=$PROJECT_ID

echo "Deploying $SERVICE_NAME to Cloud Run in $PROJECT_ID / $REGION..."
gcloud run deploy $SERVICE_NAME \
  --source . \
  --region $REGION \
  --allow-unauthenticated \
  --port 8080 \
  --project=$PROJECT_ID \
  --timeout=3600 \
  --min-instances=1 \
  --memory=2Gi \
  --no-cpu-throttling \
  --set-env-vars="GOOGLE_GENAI_USE_VERTEXAI=1,GOOGLE_CLOUD_PROJECT=$PROJECT_ID,GOOGLE_CLOUD_LOCATION=$REGION,REPORT_STORAGE_BUCKET=$REPORT_BUCKET"

SERVICE_URL=$(gcloud run services describe $SERVICE_NAME \
  --region $REGION \
  --project=$PROJECT_ID \
  --format="value(status.url)")

echo ""
echo "✅ Deployed: $SERVICE_URL"
echo "🖥  Dev UI:  $SERVICE_URL/dev-ui/"
echo ""
echo "ℹ️  The Cloud Run service account needs Vertex AI User role:"
echo "   PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format='value(projectNumber)')"
echo "   gcloud projects add-iam-policy-binding $PROJECT_ID \\"
echo "     --member=\"serviceAccount:\${PROJECT_NUMBER}-compute@developer.gserviceaccount.com\" \\"
echo "     --role=\"roles/aiplatform.user\""

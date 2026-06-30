#!/usr/bin/env python3
"""
Upload TruClaw policy for software_assistant to GCS.

Reads the policy from software_bug_assistant/TruClaw-Policies.json and uploads to:
  gs://truclaw-medical-reports/truclaw/policies/software_assistant/TruClaw-Policies.json

Run from the software-bug-assistant directory:
  ~/adk/.venv/bin/python scripts/update_policy_software_bug_assistant.py
"""

import json
from pathlib import Path

from google.cloud import storage

BUCKET = "truclaw-medical-reports"
BLOB   = "truclaw/policies/software_assistant/TruClaw-Policies.json"

POLICY_FILE = Path(__file__).parent.parent / "software_bug_assistant" / "TruClaw-Policies.json"


def main():
    if not POLICY_FILE.exists():
        raise FileNotFoundError(f"Policy file not found: {POLICY_FILE}")

    policy = json.loads(POLICY_FILE.read_text())
    print(f"Loaded policy version={policy.get('version')} agentId={policy.get('agentId')}")

    client = storage.Client()
    blob = client.bucket(BUCKET).blob(BLOB)

    try:
        existing = json.loads(blob.download_as_text())
        print(f"Existing policy: version={existing.get('version')} agentId={existing.get('agentId')}")
    except Exception:
        print("No existing policy — uploading fresh.")

    blob.upload_from_string(json.dumps(policy, indent=2, sort_keys=True), content_type="application/json")
    print(f"Uploaded gs://{BUCKET}/{BLOB}")
    print("Done. Restart/redeploy software-bug-assistant to pick up new policy.")


if __name__ == "__main__":
    main()

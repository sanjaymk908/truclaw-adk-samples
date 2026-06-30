#!/usr/bin/env python3
"""
Upload TruClaw policy for SupplyChainAgent to GCS.

Reads the policy from supply_chain/TruClaw-Policies.json and uploads it to:
  gs://truclaw-medical-reports/truclaw/policies/SupplyChainAgent/TruClaw-Policies.json

Run from the supply-chain agent directory:
  python3 scripts/update_policy_supply_chain.py
"""

import json
import os
from pathlib import Path

from google.cloud import storage

BUCKET = "truclaw-medical-reports"
BLOB   = "truclaw/policies/SupplyChainAgent/TruClaw-Policies.json"

# Path to the policy JSON file, relative to this script's parent directory
POLICY_FILE = Path(__file__).parent.parent / "supply_chain" / "TruClaw-Policies.json"


def main():
    if not POLICY_FILE.exists():
        raise FileNotFoundError(f"Policy file not found: {POLICY_FILE}")

    policy = json.loads(POLICY_FILE.read_text())
    print(f"Loaded policy version={policy.get('version')} agentId={policy.get('agentId')}")

    client = storage.Client()
    blob = client.bucket(BUCKET).blob(BLOB)

    # Check if a policy already exists and show diff summary
    try:
        existing = json.loads(blob.download_as_text())
        print(f"Existing policy found: version={existing.get('version')} agentId={existing.get('agentId')}")
    except Exception:
        print("No existing policy found — uploading fresh.")

    updated = json.dumps(policy, indent=2, sort_keys=True)
    blob.upload_from_string(updated, content_type="application/json")
    print(f"Uploaded gs://{BUCKET}/{BLOB}")
    print("Done. Restart/redeploy supply-chain to pick up new policy.")


if __name__ == "__main__":
    main()

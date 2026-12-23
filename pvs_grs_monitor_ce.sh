#!/bin/bash
set -e

# --- Configuration ---
# We use the environment variable injected by Code Engine
API_KEY="${PVS_MONITOR_API_KEY}"
LOGS_INSTANCE_ID="f6927a6a-a0b3-4f0b-9ec0-796277817c79"
LOGS_REGION="us-south"
LOGS_INGRESS_URL="https://${LOGS_INSTANCE_ID}.ingress.${LOGS_REGION}.logs.cloud.ibm.com"

WORKSPACES=("9c27948b-e71d-41c1-8375-cf6ff0d70942:Primary-dal10" "773bc2b7-77b2-478d-b7a1-04df81c1d190:Secondary-wdc07")
MONITORED_RESOURCES=("3125ae65-b2c5-45b8-9153-ebef35e63686")

# DEBUG: Check if the API key is actually present (but hide the actual key)
if [ -z "$API_KEY" ]; then
  echo "CRITICAL ERROR: PVS_MONITOR_API_KEY is EMPTY. The secret mapping in Code Engine is not working."
  exit 1
else
  echo "API Key detected. Length: ${#API_KEY} characters."
fi

echo "Authenticating ibmcloud CLI..."
# Using --apikey with a variable. We wrap it in quotes to handle any special characters.
ibmcloud login --apikey "$API_KEY" -r us-south > /dev/null

echo "Obtaining bearer token for Logs Ingress..."
TOKEN=$(ibmcloud iam oauth-tokens | grep -v "Your IAM token" | tr -d ' ')

if [ -z "$TOKEN" ] || [ "$TOKEN" == "null" ]; then
  echo "Error: Failed to obtain IAM token"
  exit 1
fi

PAYLOAD_ARRAY=()

for WS_ENTRY in "${WORKSPACES[@]}"; do
  IFS=':' read -r WS_GUID WS_LABEL <<< "$WS_ENTRY"
  echo "Polling workspace: $WS_LABEL ($WS_GUID)..."
  
  ibmcloud pi workspace select "$WS_GUID" > /dev/null 2>&1 || { echo "Failed to select workspace $WS_GUID"; continue; }

  for RES_ID in "${MONITORED_RESOURCES[@]}"; do
    echo "  Collecting data for resource $RES_ID..."
    VOL_JSON=$(ibmcloud pi volume get "$RES_ID" --json)
    VG_JSON=$(ibmcloud pi volume-group storage-details "$RES_ID" --json)

    RESOURCE_DATA=(jq -n \
      --arg ts "(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
      --arg ws "WS_LABEL" \
      --arg res "RES_ID" \
      --argjson vol "VOL_JSON" \
      --argjson vg "VG_JSON" \
      '{
        timestamp: $ts,
        workspace: $ws,
        resource_id: $res,
        primaryRole: ($vol.primaryRole // "unknown"),
        replicationEnabled: ($vol.replicationEnabled // "unknown"),
        replicationStatus: ($vol.replicationStatus // "unknown"),
        mirroringState: ($vg.mirroringState // "unknown"),
        consistencyGroupName: ($vg.consistencyGroupName // "unknown")
      }')
    
    PAYLOAD_ARRAY+=("$RESOURCE_DATA")
  done
done

FINAL_PAYLOAD=(printf '%s\n' "{PAYLOAD_ARRAY[@]}" | jq -s '.')
echo "Sending data to IBM Cloud Logs..."
RESPONSE=$(curl -s -X POST "LOGS_INGRESS_URL" \
  -H "Authorization: Bearer TOKEN" \
  -H "Content-Type: application/json" \
  -d "$FINAL_PAYLOAD")

echo "Ingress Response: $RESPONSE"


#!/bin/bash

# No sensitive default values in script
VCF_IP=""
VCF_USER=""
VCF_PASS=""
CA_CERT_FILE=""
JSON_FILE=""

usage() {
  echo "Usage: $0 [-a IP_ADDRESS] [-u USER] [-p PASS] [-c CA_CERT_FILE] [-j JSON_FILE]"
  exit 1
}

# First pass: check for -j <jsonfile>
ARGS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -j)
      JSON_FILE="$2"; shift 2;;
    *)
      ARGS+=("$1")
      if [[ $# -gt 1 ]]; then ARGS+=("$2"); fi
      shift 2;;
  esac
done

# If no JSON file specified, use vcf-defaults.json if it exists
if [[ -z "$JSON_FILE" && -f "vcf-defaults.json" ]]; then
  JSON_FILE="vcf-defaults.json"
fi

# If JSON file is specified, load values
if [[ -n "$JSON_FILE" ]]; then
  if [[ ! -f "$JSON_FILE" ]]; then
    echo "JSON file not found: $JSON_FILE"
    exit 1
  fi
  VCF_IP_JSON=$(jq -r '.VCF_IP // empty' "$JSON_FILE")
  VCF_USER_JSON=$(jq -r '.VCF_USER // empty' "$JSON_FILE")
  VCF_PASS_JSON=$(jq -r '.VCF_PASS // empty' "$JSON_FILE")
  CA_CERT_FILE_JSON=$(jq -r '.CA_CERT_FILE // empty' "$JSON_FILE")
  [[ -n "$VCF_IP_JSON" ]] && VCF_IP="$VCF_IP_JSON"
  [[ -n "$VCF_USER_JSON" ]] && VCF_USER="$VCF_USER_JSON"
  [[ -n "$VCF_PASS_JSON" ]] && VCF_PASS="$VCF_PASS_JSON"
  [[ -n "$CA_CERT_FILE_JSON" ]] && CA_CERT_FILE="$CA_CERT_FILE_JSON"
fi

# Second pass: process remaining args (command-line takes precedence)
set -- "${ARGS[@]}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    -a)
      VCF_IP="$2"; shift 2;;
    -u)
      VCF_USER="$2"; shift 2;;
    -p)
      VCF_PASS="$2"; shift 2;;
    -c)
      CA_CERT_FILE="$2"; shift 2;;
    *)
      usage;;
  esac
done

# Check required values
if [[ -z "$VCF_IP" || -z "$VCF_USER" || -z "$VCF_PASS" || -z "$CA_CERT_FILE" ]]; then
  echo "One or more required parameters are missing."
  usage
fi

# Check required commands
for cmd in curl jq; do
  command -v $cmd >/dev/null 2>&1 || { echo "$cmd is required but not installed."; exit 1; }
done

# Check CA certificate file exists
if [[ ! -f "$CA_CERT_FILE" ]]; then
  echo "CA certificate file not found: $CA_CERT_FILE"
  exit 1
fi

# Get access token
TOKEN_RESPONSE=$(curl -sk -X POST -H 'Content-Type: application/json' \
  -d "{ \"username\": \"$VCF_USER\", \"password\": \"$VCF_PASS\" }" \
  https://$VCF_IP/v1/tokens)

ACCESS_TOKEN=$(echo "$TOKEN_RESPONSE" | jq -r .accessToken)
if [[ -z "$ACCESS_TOKEN" || "$ACCESS_TOKEN" == "null" ]]; then
  echo "Failed to get access token."
  echo "$TOKEN_RESPONSE"
  exit 1
fi

# Register certificate
CERT_CONTENT=$(awk '{printf "%s\\n", $0}' "$CA_CERT_FILE")
REGISTER_RESPONSE=$(curl -sk -X POST -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{ \"certificate\": \"$CERT_CONTENT\", \"certificateUsageType\": \"TRUSTED_FOR_OUTBOUND\" }" \
  https://$VCF_IP/v1/sddc-manager/trusted-certificates)

echo "$REGISTER_RESPONSE"
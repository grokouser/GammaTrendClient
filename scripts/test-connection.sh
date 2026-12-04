#!/usr/bin/env bash
# =============================================================================
# GammaTrendClient - Test Connection (WSL Bash)
# =============================================================================
# Alternative to the GUI "Test Connection" button for users running the
# GammaTrendClient under WSL.
#
# Usage:
#   ./scripts/test-connection.sh [URL]
#
# Default URL: https://localhost:1445/api   (via SSH tunnel to nginx)
#
# Exits 0 if the server responds, non-zero otherwise.
# =============================================================================
set -uo pipefail

URL="${1:-https://localhost:1445/api}"
ENDPOINT="detectors"

# Strip trailing slash
URL="${URL%/}"

# Build the full test URL: <base>/<endpoint>?mode=json
TEST_URL="${URL}/${ENDPOINT}?mode=json"

echo "=============================================="
echo " GammaTrendClient - Connection Test (WSL)"
echo "=============================================="
echo " Target URL: ${TEST_URL}"
echo

# Check if curl is available
if ! command -v curl >/dev/null 2>&1; then
    echo "ERROR: curl is not installed. Install it (sudo apt install curl) and re-run."
    exit 1
fi

echo "Checking SSH tunnel (localhost:1445)..."
if ! curl -sk -o /dev/null -w "%{http_code}" --max-time 5 "https://localhost:1445/api/charts?mode=json" 2>/dev/null | grep -qE '^(200|401|403)$'; then
    echo "WARNING: Could not reach https://localhost:1445."
    echo "         Make sure the SSH tunnel is active:"
    echo "           ssh -A -L 1445:127.0.0.1:443 -L 22437:localhost:22437 -L 22438:localhost:22438 -R 2222:localhost:22 thurston@corp.h3dgamma.com@192.168.2.38"
    echo
fi

echo "Testing connection to: ${TEST_URL}"
echo

HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" --max-time 10 "${TEST_URL}" 2>&1) || true

if [[ "${HTTP_CODE}" == "200" ]]; then
    echo "SUCCESS: Server responded with HTTP 200."
    echo "         The GammaTrendClient should be able to connect."
    exit 0
elif [[ -n "${HTTP_CODE}" ]]; then
    echo "SERVER REACHED but returned HTTP ${HTTP_CODE}."
    echo "         The server is running but may require authentication or a different path."
    exit 0
else
    echo "FAILED: Could not reach the server at ${TEST_URL}."
    echo
    echo "Troubleshooting:"
    echo "  1. Verify the SSH tunnel is running on this WSL machine."
    echo "  2. Verify H3DPolarisSServer is running on the office machine."
    echo "  3. In GammaTrendClient, check 'Allow self-signed SSL certificates'."
    echo "  4. Try: curl -sk '${TEST_URL}'"
    exit 1
fi
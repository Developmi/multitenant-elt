#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# Manual execution helper for multitenant-elt production container
# Uses the pre-built GHCR image (zero local compilation or git clones needed)
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Resolve clients volume whether running standalone in /opt/agency or inside repo
if [ -d "./clients" ]; then
    export CLIENTS_VOLUME="./clients"
elif [ -d "../clients" ]; then
    export CLIENTS_VOLUME="../clients"
else
    export CLIENTS_VOLUME="./clients"
fi

if [ $# -eq 0 ]; then
    cat <<EOF
multitenant-elt production manual runner

Usage: ./run.sh <command> [options]

Common Commands:
  ./run.sh pipeline                   # Run full pipeline for all active clients
  ./run.sh pipeline --client acme     # Run pipeline for a specific client
  ./run.sh auth meta                  # Run interactive Meta token wizard
  ./run.sh auth tiktok --client acme  # Run interactive TikTok OAuth v2 wizard
  ./run.sh dbt build                  # Run all dbt staging and mart models
  ./run.sh dbt test                   # Run dbt data quality assertions
  ./run.sh connector meta --client acme # Run standalone connector extraction
  ./run.sh cli --help                 # View complete CLI documentation

Note: All executions run in an isolated ephemeral container that self-destructs upon exit.
EOF
    exit 0
fi

COSIGN_BIN=""
if [ -x "../tools/bin/cosign" ]; then
    COSIGN_BIN="../tools/bin/cosign"
elif command -v cosign >/dev/null 2>&1; then
    COSIGN_BIN="$(command -v cosign)"
else
    echo "ERROR: cosign is required to verify the pipeline image before execution." >&2
    exit 1
fi

PIPELINE_IMAGE="$(awk '/^  pipeline:/,/^[^ ]/{if ($1 == "image:") {print $2; exit}}' compose.prod.yaml)"
if [ -z "${PIPELINE_IMAGE}" ]; then
    echo "ERROR: could not resolve pipeline image from compose.prod.yaml" >&2
    exit 1
fi

"${COSIGN_BIN}" verify \
    --certificate-identity-regexp '^https://github\.com/Developmi/multitenant-elt/\.github/workflows/build\.yml@refs/(heads/main|tags/v.*)$' \
    --certificate-oidc-issuer 'https://token.actions.githubusercontent.com' \
    "${PIPELINE_IMAGE}" >/dev/null

exec docker compose -f compose.prod.yaml run --rm pipeline "$@"

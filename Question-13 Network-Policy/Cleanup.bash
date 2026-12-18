#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Deleting namespaces 'frontend' and 'backend'..."
kubectl delete namespace frontend backend --ignore-not-found --wait=true

echo "Removing generated NetworkPolicy YAML files in ${SCRIPT_DIR}..."
rm -f "${SCRIPT_DIR}/network-policy-1.yaml" \
      "${SCRIPT_DIR}/network-policy-2.yaml" \
      "${SCRIPT_DIR}/network-policy-3.yaml"

echo "Cleanup complete for Question-13 Network-Policy."

#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Deleting namespace 'echo-sound' (removes Ingress 'echo', Service 'echo-service', Deployment 'echo')..."
kubectl delete namespace echo-sound --ignore-not-found --wait=true

echo "Removing temporary manifest files in ${SCRIPT_DIR}..."
rm -f "${SCRIPT_DIR}/echo-ingress.yaml"

if grep -q "example.org" /etc/hosts 2>/dev/null; then
    echo "Removing 'example.org' entry from /etc/hosts..."
    sudo sed -i '/example\.org/d' /etc/hosts
fi

echo "Cleanup complete for Question-12 Ingress."

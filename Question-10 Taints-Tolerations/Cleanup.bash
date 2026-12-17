#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Remove test pods created during Question 10
kubectl delete pod nginx nginx-fail --ignore-not-found --wait=true

# Remove the PERMISSION=granted:NoSchedule taint from any node that has it
for node in $(kubectl get nodes -o jsonpath='{.items[*].metadata.name}'); do
    kubectl taint nodes "$node" PERMISSION=granted:NoSchedule- 2>/dev/null || true
done

# Clean up any temporary manifests
rm -f "${SCRIPT_DIR}/nginx.yaml" "${SCRIPT_DIR}/nginx-fail.yaml"

echo "Cleanup complete for $(basename "$SCRIPT_DIR")."

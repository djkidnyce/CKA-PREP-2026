#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Deleting StorageClass 'local-storage'..."
kubectl delete storageclass local-storage --ignore-not-found

echo "Removing temporary manifest files in ${SCRIPT_DIR}..."
rm -f "${SCRIPT_DIR}/local-storage.yaml"

echo "Cleanup complete for Question-14 Storage-Class."

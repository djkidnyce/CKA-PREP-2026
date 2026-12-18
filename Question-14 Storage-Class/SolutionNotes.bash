#!/bin/bash

# Question 14: StorageClass Solution Notes
#
# Resources needed:
# https://kubernetes.io/docs/concepts/storage/storage-classes/
# https://kubernetes.io/docs/tasks/administer-cluster/change-default-storage-class/

# Step 1: Inspect existing StorageClasses (note any currently marked default)
kubectl get storageclass

# Step 2: Create 'local-storage' (non-default)
# Note: The valid value is 'WaitForFirstConsumer' (not WaitForFirstCustomer).
cat << 'YAML' > ./local-storage.yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-storage
provisioner: rancher.io/local-path
volumeBindingMode: WaitForFirstConsumer
YAML

kubectl apply -f ./local-storage.yaml

# Step 3: Patch 'local-storage' to make it the default StorageClass or use the edit command to add the annotation manually
kubectl edit sc local-storage
# If annotations: already exists, add the key-value pair under it. If not, add it right under metadata:
# metadata:
#  annotations:
#    storageclass.kubernetes.io/is-default-class: "true"

# or kubectl annotate sc local-storage storageclass.kubernetes.io/is-default-class="true" --overwrite
kubectl annotate sc local-storage storageclass.kubernetes.io/is-default-class="true" --overwrite
# or use the patch command below:
kubectl patch storageclass local-storage \
  -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'

# Step 4: If another StorageClass is also marked (default), unset it
# Replace <other-sc> with the name from Step 1:
# kubectl patch storageclass <other-sc> \
#   -p '{"metadata": {"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'

# Step 5: Verify only 'local-storage' is default
kubectl get storageclass

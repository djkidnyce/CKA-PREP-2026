#!/bin/bash

# Question 13: NetworkPolicy Selection Solution Notes
#
# Resources needed:
# https://kubernetes.io/docs/concepts/services-networking/network-policies/

# Step 1: Inspect the existing namespaces, deployments, labels, and service
kubectl get ns --show-labels
kubectl get deploy,svc,pods -n backend --show-labels
kubectl get deploy,pods -n frontend --show-labels

# Step 2: Inspect all three candidate NetworkPolicy manifests in this directory
ls -l ./network-policy-*.yaml
cat ./network-policy-1.yaml   # policy-x
cat ./network-policy-2.yaml   # policy-y
cat ./network-policy-3.yaml   # policy-z

# Step 3: Compare each policy
# - network-policy-1.yaml (policy-x):
#   podSelector: {} and ingress: [{}] -> ALLOWS ALL ingress traffic to ALL pods in 'backend'. (Too permissive)
#
# - network-policy-2.yaml (policy-y):
#   Targets app=backend on TCP/80, but allows from namespace label name=frontend OR the entire 172.16.0.0/16 CIDR. (Too permissive)
#
# - network-policy-3.yaml (policy-z):
#   Targets app=backend on TCP/80 and restricts ingress to the frontend namespace/pods. (Least permissive of the three)

# Step 4: Apply the least permissive policy (policy-z)
kubectl apply -f ./network-policy-3.yaml

# Step 5: Verify the applied NetworkPolicy
kubectl get networkpolicy -n backend
kubectl describe networkpolicy policy-z -n backend

# ---------------------------------------------------------------------------
# IMPORTANT EXAM CAVEAT: OR vs. AND in ingress.from selectors
# ---------------------------------------------------------------------------
# In network-policy-3.yaml (policy-z), the 'from' list has TWO separate items
# (two leading dashes):
#
#   from:
#   - namespaceSelector:
#       matchLabels:
#         name: frontend
#   - podSelector:
#       matchLabels:
#         app: frontend
#
# In Kubernetes NetworkPolicies, separate list items are evaluated as OR:
#   (any pod in a namespace labeled name=frontend) OR (any pod in 'backend' labeled app=frontend).
#
# To require AND (only pods labeled app=frontend INSIDE the 'frontend' namespace),
# omit the second dash so both selectors live in the same list item, and note
# that Kubernetes automatically labels namespaces with kubernetes.io/metadata.name:
#
#   from:
#   - namespaceSelector:
#       matchLabels:
#         kubernetes.io/metadata.name: frontend
#     podSelector:
#       matchLabels:
#         app: frontend

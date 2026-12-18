#!/bin/bash

# Question 13: NetworkPolicy Selection

# Context:
#   Two deployments are running in separate namespaces:
#   - 'frontend-deployment' in the 'frontend' namespace (label: app=frontend)
#   - 'backend-deployment' in the 'backend' namespace (label: app=backend), exposed via 'backend-service' on TCP port 80
#
#   Three candidate NetworkPolicy YAML files are located in this question directory:
#   - ./network-policy-1.yaml (policy-x)
#   - ./network-policy-2.yaml (policy-y)
#   - ./network-policy-3.yaml (policy-z)

# Task:
#   Inspect all three NetworkPolicy manifests in this directory.
#   Identify and apply the policy that allows communication from the frontend deployment
#   to the backend deployment in the least permissive manner.

# Video Link - https://youtu.be/rA8mXYTU0W8

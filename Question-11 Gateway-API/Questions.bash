#!/bin/bash

# Question 11: Migrate Ingress to Kubernetes Gateway API

# Context:
#   An existing web application is exposed via an Ingress resource named 'web' (inspect its namespace,
#   TLS secret, and backend service details before migrating). A GatewayClass named 'nginx-class' is
#   already installed in the cluster.
#
#   You are tasked with migrating the traffic routing and HTTPS configuration from the 'web' Ingress
#   to the Kubernetes Gateway API.

# Task:
#   1. Create a Gateway resource named 'web-gateway' (in the same namespace as the 'web' Ingress):
#      - Use the existing GatewayClass 'nginx-class'.
#      - Configure an HTTPS listener on port 443 for hostname 'gateway.web.k8s.local'.
#      - Reference the same TLS Secret used by the existing 'web' Ingress so HTTPS access is preserved.
#
#   2. Create an HTTPRoute resource named 'web-route' (in the same namespace as 'web-gateway'):
#      - Attach the route to 'web-gateway' via 'parentRefs'.
#      - Set the hostname to 'gateway.web.k8s.local'.
#      - Replicate the path routing rules and backend Service/port targets defined in the 'web' Ingress.
#
# Note:
#   Do not delete the existing 'web' Ingress unless instructed otherwise.

# Video link - https://youtu.be/G9zispvOCHE

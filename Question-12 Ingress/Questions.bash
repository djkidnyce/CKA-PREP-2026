#!/bin/bash

# Question 12: Ingress

# Context:
#   An existing application Deployment named 'echo' is running in the 'echo-sound' namespace.
#   An NGINX Ingress Controller with IngressClass 'nginx' is already installed in the cluster.

# Task:
#   1. Expose the 'echo' Deployment using a Service named 'echo-service' in the 'echo-sound'
#      namespace:
#      - Type: NodePort
#      - Port: 8080
#
#   2. Create a new Ingress resource named 'echo' in the 'echo-sound' namespace:
#      - Use IngressClass 'nginx'.
#      - Configure a rule for host 'example.org' and path '/echo' (pathType: Prefix).
#      - Route traffic to backend Service 'echo-service' on port 8080.
#
#   3. Verify availability:
#      - Confirm the NodePort Service responds with HTTP 200:
#        curl -o /dev/null -s -w "%{http_code}\n" http://<NODE_IP>:<NODE_PORT>/echo
#      - Confirm the Ingress responds with HTTP 200:
#        curl -o /dev/null -s -w "%{http_code}\n" http://example.org/echo
#
# Note:
#   Ensure /etc/hosts maps your node's IP address to 'example.org' if testing the Ingress hostname locally.

# Video Link - https://youtu.be/sy9zABvDedQ

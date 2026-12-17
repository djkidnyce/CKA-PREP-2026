#!/bin/bash

# Question 11: Migrate Ingress to Kubernetes Gateway API Solution Notes
#
# Resources needed:
# https://kubernetes.io/docs/concepts/services-networking/gateway/#api-kind-gateway
# https://kubernetes.io/docs/concepts/services-networking/gateway/#api-kind-httproute
# https://gateway-api.sigs.k8s.io/guides/user-guides/tls/#listeners-and-tls

echo 'set nu et ts=2 sw=2 ai' >> ~/.vimrc # Set up vim for editing yaml files

# Step 1: Inspect existing assets (host, secret, backend service/port)
#kubectl describe ingress web # Only shows a summary of web
#kubectl describe secret web-tls # Only shows a summary of web-tls

# We can use the following commands to get the details of the existing assets:
kubectl get ingress web -o yaml # to see the host, backend service/port, and path in the cli
kubectl get ingress web -o yaml > web-ingress.yaml # to save the output to a file for reference
# From here we get the host (gateway.web.k8s.local) and the backend service/port (web-service:80) and path (/).
# We also see that the TLS secret is web-tls.
# We also need to know the name of the secret (web-tls) so we can reference it in the Gateway resource.
# We use this information to create the Gateway and HTTPRoute resources.

# Now we want to create a gateway resource that mirrors the Ingress host and TLS configuration.
# Using the resources from https://kubernetes.io/docs/concepts/services-networking/gateway/#api-kind-gateway
# and modifying it to match the Ingress host and TLS configuration.
# We also copy the TLS info from https://gateway-api.sigs.k8s.io/guides/user-guides/tls/#listeners-and-tls
# We only need the following from the TLS link:
# tls:
#   mode: Terminate # If protocol is `TLS`, `Passthrough` is another possible mode
#   certificateRefs:
#   - kind: Secret
#     group: ""
#     name: default-cert
# This goes right after the hostname in the listener. We will change the name of the secret to web-tls.
# Remove the group: "" line since it is not needed.

kubectl get secret web-tls -o yaml

# Step 2: Create Gateway (mirrors Ingress host + TLS)
cat << 'YAML' > gw.yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: web-gateway
spec:
  gatewayClassName: nginx-class
  listeners:
  - name: https
    protocol: HTTPS
    port: 443
    hostname: gateway.web.k8s.local
    tls:
      mode: Terminate
      certificateRefs:
      - kind: Secret
        name: web-tls
YAML
kubectl apply -f gw.yaml
kubectl get gateway

# Step 3: Create HTTPRoute (mirrors Ingress rules)
cat << 'YAML' > http.yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: web-route
spec:
  parentRefs:
  - name: web-gateway
  hostnames:
  - "gateway.web.k8s.local"
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /
    backendRefs:
    - name: web-service
      port: 80
YAML
kubectl apply -f http.yaml

# Step 4: Verify
kubectl describe gateway web-gateway
kubectl describe httproute web-route

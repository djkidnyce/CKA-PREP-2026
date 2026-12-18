#!/bin/bash

# Question 12: Ingress Solution Notes
#
# Resources needed:
# https://kubernetes.io/docs/reference/kubectl/generated/kubectl_expose/
# https://kubernetes.io/docs/concepts/services-networking/ingress/


# Step 1: Inspect the existing namespace, deployment, and ingress class
kubectl get all -n echo-sound
kubectl get ingressclass

# Step 2: Expose Deployment 'echo' as NodePort Service 'echo-service' on port 8080
# https://kubernetes.io/docs/reference/kubectl/generated/kubectl_expose/
kubectl expose deployment echo -n echo-sound --port=8080 --name=echo-service --type=NodePort

# Verify Service and grab the assigned NodePort
kubectl -n echo-sound get svc echo-service

# Step 3: Create Ingress 'echo' in namespace 'echo-sound' for http://example.org/echo
# https://kubernetes.io/docs/concepts/services-networking/ingress/#the-ingress-resource
cat << 'YAML' > echo-ingress.yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: echo
  namespace: echo-sound
spec:
  ingressClassName: nginx
  rules:
  - host: example.org
    http:
      paths:
      - path: /echo
        pathType: Prefix
        backend:
          service:
            name: echo-service
            port:
              number: 8080
YAML
kubectl apply -f echo-ingress.yaml

# Alternative one-liner (imperative):
kubectl create ingress echo -n echo-sound --class=nginx --rule="example.org/echo=echo-service:8080"

# Step 4: Ensure /etc/hosts points example.org to the ingress controller node IP
NODE_IP=$(kubectl get pod -n ingress-nginx -l app.kubernetes.io/component=controller -o jsonpath='{.items[0].status.hostIP}')
echo "Ingress Node IP: $NODE_IP"
grep example.org /etc/hosts
# If missing or outdated:
# sudo sed -i '/example\.org/d' /etc/hosts
# echo "$NODE_IP example.org" | sudo tee -a /etc/hosts

# Step 5: Verify both NodePort and Ingress endpoints return HTTP 200
NODE_PORT=$(kubectl -n echo-sound get svc echo-service -o jsonpath='{.spec.ports[0].nodePort}')
curl -o /dev/null -s -w "%{http_code}\n" "http://${NODE_IP}:${NODE_PORT}/echo"
curl -o /dev/null -s -w "%{http_code}\n" http://example.org/echo

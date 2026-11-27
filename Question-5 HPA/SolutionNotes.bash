# Question 5: HorizontalPodAutoscaler (HPA) Solution Notes
# Target Deployment: apache-deployment
# HPA Name: apache-server
# Namespace: autoscale
#
# References:
# https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/
# https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/

# 1. Check if an HPA named apache-server already exists in the autoscale namespace
kubectl get hpa apache-server -n autoscale

# 2. Generate a base HPA manifest in the current directory (pwd) using --dry-run=client
kubectl autoscale deployment apache-deployment --cpu=50% --min=1 --max=4 -n autoscale --dry-run=client -o yaml > ./hpa.yaml

# 3. Edit ./hpa.yaml in Vim:
#    - Set metadata.name to: apache-server
#    - Confirm spec.scaleTargetRef.name is: apache-deployment
#    - Add spec.behavior:
#        scaleDown:
#          stabilizationWindowSeconds: 30
vim ./hpa.yaml

# Expected ./hpa.yaml structure:
# apiVersion: autoscaling/v2
# kind: HorizontalPodAutoscaler
# metadata:
#   name: apache-server
#   namespace: autoscale
# spec:
#   scaleTargetRef:
#     apiVersion: apps/v1
#     kind: Deployment
#     name: apache-deployment
#   minReplicas: 1
#   maxReplicas: 4
#   metrics:
#   - type: Resource
#     resource:
#       name: cpu
#       target:
#         type: Utilization
#         averageUtilization: 50
#   behavior:
#     scaleDown:
#       stabilizationWindowSeconds: 30

# 4. Apply the local manifest
kubectl apply -f ./hpa.yaml

# 5. Verify the HPA and run the local verification script
kubectl get hpa apache-server -n autoscale
./VerifySolution.bash
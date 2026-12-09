cat << 'EOF' > ./SolutionNotes.bash
#!/bin/bash

# Question 10: Taints & Tolerances Solution Notes
#
# Reference:
# https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/
# https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/#concepts
# - Taints are applied to a node and allow the node to repel a set of pods.
# - Tolerations are applied to pods and allow (but do not require) pods to schedule onto nodes with matching taints.

# 1. Identify the node name and apply the taint PERMISSION=granted:NoSchedule
kubectl get nodes -o name
kubeNode=$(kubectl get nodes --no-headers | awk '{print $1}' | head -n 1)
echo "Tainting node: $kubeNode"

kubectl taint nodes "$kubeNode" PERMISSION=granted:NoSchedule
kubectl describe node "$kubeNode" | grep -i taints

# 2. Create Pod 'nginx' with a matching toleration (properly indented YAML)
cat << 'YAML' > pod.yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx
spec:
  containers:
  - name: nginx
    image: nginx
  tolerations:
  - key: PERMISSION
    operator: Equal
    value: granted
    effect: NoSchedule
YAML

kubectl apply -f pod.yaml
kubectl get pods
kubectl describe pod nginx | grep -i node

# 3. Negative test (optional) — un-tolerated pod should stay Pending
cat << 'YAML' > podfailure.yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-fail
spec:
  containers:
  - name: nginx
    image: nginx
YAML

kubectl apply -f podfailure.yaml
kubectl describe pod nginx-fail

# 4. Run verification script (auto-cleans taint and pods when transitioning to Question 11)
./VerifySolution.bash

# Manual cleanup commands (if not using vs transition cleanup):
# kubectl taint nodes "$kubeNode" PERMISSION=granted:NoSchedule-
# kubectl delete pod nginx-fail nginx --ignore-not-found
EOF
chmod +x ./SolutionNotes.bash
bash -n ./SolutionNotes.bash
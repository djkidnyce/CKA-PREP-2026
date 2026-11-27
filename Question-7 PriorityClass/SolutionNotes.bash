# Question 7: PriorityClass Solution Notes
# Namespace: priority
# Target Deployment: busybox-logger
# Note: PriorityClass objects are cluster-scoped (kubectl ignores -n on 'pc' commands).
#
# Reference:
# https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/

# 1. Check existing PriorityClasses to inspect user-critical's value (e.g., 1000)
kubectl get pc

# 2. Create PriorityClass 'high-priority' with value 1 less than user-critical (999)
kubectl create priorityclass high-priority --value=999 --description="high priority"

# 3. Confirm 'high-priority' was created
kubectl get pc

# 4. Edit the busybox-logger Deployment in the 'priority' namespace
#    Place 'priorityClassName: high-priority' under spec.template.spec (NOT spec.template.metadata.labels):
#    spec:
#      template:
#        spec:
#          priorityClassName: high-priority
#          containers:
#          ...
kubectl edit deployment busybox-logger -n priority

# 5. Watch the old pod terminate and the new pod roll out
kubectl get pods -n priority

# 6. Verify Priority and Priority Class Name on the new pod and run vs
kubectl describe pods -n priority | grep -i priority
./VerifySolution.bash
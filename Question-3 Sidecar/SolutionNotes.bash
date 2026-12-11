# Patch wordpress deployment to add shared volume + sidecar
# Useful reference: https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/#sidecar-example

# This task can be done a few ways.
# 1. You can patch the existing deployment using kubectl patch command
# 2. You can edit the existing deployment using kubectl edit command
# 3. You can delete the existing deployment and re-create it with the new configuration

# I decided to edit the existing deployment using kubectl edit deployment wordpress
# I copied what I needed from the reference link above and added it to the existing deployment spec.
# Made the necessary changes to the spec and saved the file.
# I restarted the deployment and verified that the changes were applied successfully.
# Using kubectl restart rollout deployment wordpress

cat <<'EOF' | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: wordpress
spec:
  template:
    spec:
      volumes:
      - name: log
        emptyDir: {}
      containers:
      - name: wordpress
        volumeMounts:
        - name: log
          mountPath: /var/log
      - name: sidecar
        image: busybox:stable
        command: ["/bin/sh","-c","tail -f /var/log/wordpress.log"]
        volumeMounts:
        - name: log
          mountPath: /var/log
EOF

# I checked the rollout status
kubectl rollout status deployment wordpress

# I verified that the changes were applied successfully by checking the pods and logs
kubectl get pods -l app=wordpress 
kubectl describe deployment wordpress
# This is a good example of how to add a sidecar container to an existing deployment in Kubernetes. The sidecar container can be used for various purposes, such as logging, monitoring, or proxying requests. In this case, the sidecar container is used to tail the logs of the main wordpress container and write them to a shared volume.
# The following commands can be used to verify that the sidecar container is running and tailing the logs of the main wordpress container but is not required for the solution. I included them here for reference.
#kubectl logs -f deployment/wordpress -c sidecar
#ubectl logs -f deployment/wordpress -c wordpress
#kubectl exec -it deployment/wordpress -- ls /var/log
#kubectl exec -it deployment/wordpress -- cat /var/log/wordpress.log
#kubectl exec -it deployment/wordpress -- tail -f /var/log/wordpress.log
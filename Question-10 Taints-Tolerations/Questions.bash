# Question: Taints & Tolerances

# Context:
#   Your cluster has a worker node named <your-node-name> (verify node names with kubectl get nodes). 
#   You need to restrict normal pod scheduling on this node while still allowing a specific workload to run on it.

# Tasks:
#   Taint the node: Add a taint to node <your-node-name> with key PERMISSION, value granted, and effect NoSchedule so that pods without a matching toleration are not scheduled onto it.
#   Deploy a tolerating Pod: Create a Pod named permission-pod using image nginx that includes a toleration 
#   matching key=PERMISSION, value=granted, and effect=NoSchedule, and ensure it is scheduled onto <your-node-name>.


# Video Link - https://youtu.be/oy6Mdqt1-jk

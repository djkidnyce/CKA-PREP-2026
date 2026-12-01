# Question 8: CNI & Network Policy Solution Notes
# Install Calico (supports NetworkPolicy)
#
# Reference:
# https://kubernetes.io/docs/concepts/cluster-administration/addons/
# https://kubernetes.io/docs/concepts/services-networking/network-policies/

# 1. Check the cluster's Pod CIDR so Calico's IPPool matches kubeadm's podSubnet
kubectl cluster-info dump | grep -m 1 cluster-cidr

# 2. Install the Calico Tigera Operator manifest (v3.28.2)
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml
kubectl get all -n tigera-operator

# 3. Download custom-resources.yaml into pwd, update CIDR from 192.168.0.0/16 to 10.244.0.0/16, and apply. If Flannel was used you will want to change over to Calico.
# Why Calico instead of Flannel?
# - Flannel (kube-flannel.yml) provides pod-to-pod networking ONLY; it does NOT enforce NetworkPolicies.
# - Calico (tigera-operator.yaml) provides pod-to-pod networking AND NetworkPolicy enforcement,
#   and installs directly from manifests.
curl -sLO https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/custom-resources.yaml
sed -i 's|192.168.0.0/16|10.244.0.0/16|g' ./custom-resources.yaml
kubectl apply -f ./custom-resources.yaml
# Once this is completed correctly. Your node will turn back to ready. If you set everything up using the defaults. Change to your setup if needed.

# 4. Watch calico-system pods become Running and verify node Ready status
kubectl get pods -n calico-system -w
kubectl get nodes

# 5. Run verification script in pwd
./VerifySolution.bash
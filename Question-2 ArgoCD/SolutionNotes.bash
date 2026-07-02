# Create namespace
kubectl create namespace argocd

# Add repo and template manifests (CRDs not installed)
helm repo add argocd https://argoproj.github.io/argo-helm
helm repo update
helm template argocd argocd/argo-cd --version 7.7.3 --namespace argocd --set crds.install=false --skip-crds  > argocd-helm.yaml
helm install argocd argocd/argo-cd --version 7.7.3 --namespace argocd --set crds.install=false --skip-crds  > argocd-helm.yaml
nano argocd-helm.yaml   # confirm output

kubectl get pods -n argocd
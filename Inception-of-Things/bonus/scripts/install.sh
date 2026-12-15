#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "==> Base packages"
apt-get update -y
apt-get install -y curl git

echo "==> Docker"
if command -v docker >/dev/null 2>&1; then
    echo "Docker already present, skipping ($(docker --version))"
else
    apt-get install -y docker.io
    systemctl enable --now docker
    echo "Docker installed!"
fi
usermod -aG docker vagrant

# Install `kubectl` first:
echo "==> kubectl"
if command -v kubectl >/dev/null 2>&1; then
    echo "kubectl already present, skipping"
else
  VER=$(curl -Ls https://dl.k8s.io/release/stable.txt)
  curl -LO "https://dl.k8s.io/release/${VER}/bin/linux/amd64/kubectl"
  sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
  rm kubectl
fi

# k3d
echo "==> k3d"
if command -v k3d >/dev/null 2>&1; then
    echo "k3d already present, skipping"
else
  curl -Lo k3d https://github.com/k3d-io/k3d/releases/latest/download/k3d-linux-amd64
  sudo install -m 0755 k3d /usr/local/bin/k3d
  rm k3d
fi

echo "==> Versions"
docker --version
kubectl version --client
k3d version
grep -q "alias k=" /home/vagrant/.bashrc || echo "alias k='kubectl'" >> /home/vagrant/.bashrc

# create cluster & config
echo "==> Create cluster & config"
k3d cluster list bonus >/dev/null 2>&1 || \
  k3d cluster create bonus -p "8888:8888@loadbalancer" --wait
mkdir -p /home/vagrant/.kube
k3d kubeconfig get bonus > /home/vagrant/.kube/config
chown -R vagrant:vagrant /home/vagrant/.kube

echo "==> Create 2 namespaces 'argocd' and 'dev'"
kubectl create namespace argocd 2>/dev/null || true
kubectl create namespace dev 2>/dev/null || true
kubectl get namespaces || grep argocd

# install argoCD
echo "==> install Argo CD"
kubectl apply -n argocd --server-side --force-conflicts \
 -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# waits until the API server works
kubectl wait --for=condition=Established \
  crd/applications.argoproj.io crd/appprojects.argoproj.io --timeout=120s
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

# Run kubectl apply argocd/application.yml
echo "==> kubectl apply application.yml"
kubectl apply -f /vagrant/confs/argocd/application.yml

# echo password to see and connect
echo 
echo "==> Argo CD admin password:"
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d; echo
echo "To connect to Argo CD server, run:"
echo "vagrant ssh bonus -c 'kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0'"

#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "==> Base packages"
apt-get update -y
apt-get install -y curl git

echo "==> Swap (4G)"
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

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
  k3d cluster create bonus \
    -p "8888:8888@loadbalancer" \
    -p "8181:8181@loadbalancer" \
    --wait
mkdir -p /home/vagrant/.kube
k3d kubeconfig get bonus > /home/vagrant/.kube/config
chown -R vagrant:vagrant /home/vagrant/.kube

echo "==> Create namespaces"
for ns in argocd dev; do
  kubectl create namespace "$ns" 2>/dev/null || true
done
kubectl get namespaces | grep -E 'argocd|dev'

# install argoCD
echo "==> install Argo CD"
kubectl apply -n argocd --server-side --force-conflicts \
 -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# waits until the argoCD API server works
kubectl wait --for=condition=Established \
  crd/applications.argoproj.io crd/appprojects.argoproj.io --timeout=120s
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

echo "==> GitLab (first boot takes 5-10 min)"
kubectl apply -f /vagrant/confs/gitlab/gitlab.yml
kubectl -n gitlab rollout status deploy/gitlab --timeout=20m

# push repo to gitlab before apply argoCD/application
echo "==> Push this repo to local GitLab"
bash /vagrant/scripts/push-repo.sh

echo "==> Plug Argo CD into GitLab"
kubectl apply -f /vagrant/confs/argocd/secret.yml
kubectl apply -f /vagrant/confs/argocd/application.yml

# echo password to see and connect
echo 
echo "==> Argo CD admin password:"
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d; echo

echo "==> GitLab access: http://localhost:8181  (user: root)"
kubectl -n gitlab get secret gitlab-root \
  -o jsonpath="{.data.password}" | base64 -d; echo

echo "Argo CD UI:"
echo "vagrant ssh bonus -c 'kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0'"

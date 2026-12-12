#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

NODE_IP="192.168.56.110"

# Find the interface that holds the private IP (eth1, enp0s8, ...)
IFACE=$(ip -o -4 addr show | awk -v ip="$NODE_IP" '$4 ~ "^"ip"/" {print $2}')
[ -n "$IFACE" ] || { echo "[server] no interface with $NODE_IP" >&2; exit 1; }
echo "[server] using interface $IFACE"

apt-get update && apt-get install -y curl

curl -sfL https://get.k3s.io | \
  INSTALL_K3S_EXEC="server \
    --node-ip=$NODE_IP \
    --bind-address=$NODE_IP \
    --flannel-iface=$IFACE \
    --write-kubeconfig-mode=644" \
  K3S_TOKEN="mynodetoken" \
  sh -

echo "alias k='kubectl'" >> /home/vagrant/.bashrc

echo "[server] K3s Server VM is ready!"

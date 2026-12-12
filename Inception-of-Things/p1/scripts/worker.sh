#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

NODE_IP="192.168.56.111"
SERVER_IP="192.168.56.110"

IFACE=$(ip -o -4 addr show | awk -v ip="$NODE_IP" '$4 ~ "^"ip"/" {print $2}')
[ -n "$IFACE" ] || { echo "[worker] no interface with $NODE_IP" >&2; exit 1; }
echo "[worker] using interface $IFACE"

apt-get update && apt-get install -y curl

until curl -sk "https://$SERVER_IP:6443/ping" | grep -q pong; do
  echo "[worker] waiting for server..."; sleep 3
done
      
curl -sfL https://get.k3s.io | \
  INSTALL_K3S_EXEC="agent \
    --node-ip=$NODE_IP \
    --flannel-iface=$IFACE" \
  K3S_URL="https://$SERVER_IP:6443" \
  K3S_TOKEN="mynodetoken" \
  sh -
      
echo "[worker] K3s ServerWorker VM is ready!"
#!/usr/bin/env bash
# Fetch the K3s kubeconfig from the Hub VM and rewrite the server address.
# Usage: ./scripts/get-kubeconfig.sh <ssh_user> <hub_ip> [output_path]
set -euo pipefail

SSH_USER="${1:?ssh user required}"
HUB_IP="${2:?hub ip required}"
OUT="${3:-$HOME/.kube/k3s-hub.yaml}"

mkdir -p "$(dirname "$OUT")"
ssh -o StrictHostKeyChecking=accept-new "${SSH_USER}@${HUB_IP}" \
  'sudo cat /etc/rancher/k3s/k3s.yaml' \
  | sed "s/127.0.0.1/${HUB_IP}/" > "$OUT"
chmod 600 "$OUT"

echo "Kubeconfig written to $OUT"
echo "export KUBECONFIG=$OUT"

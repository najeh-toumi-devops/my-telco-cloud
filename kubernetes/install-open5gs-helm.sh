#!/bin/bash
set -euo pipefail
echo "Install Helm and Open5GS helm chart"
if ! command -v helm >/dev/null 2>&1; then
  curl https://raw.githubusercontent.com/helm/helm/master/scripts/get-helm-3 | bash
fi
helm repo add open5gs https://open5gs.github.io/open5gs/
helm repo update
kubectl create namespace open5gs || true
helm install 5gc open5gs/open5gs -n open5gs || true

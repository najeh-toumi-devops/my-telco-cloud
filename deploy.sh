#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "=== Update system ==="
sudo apt update && sudo apt upgrade -y

echo "=== Install prerequisites ==="
sudo apt install -y git curl wget apt-transport-https ca-certificates gnupg lsb-release software-properties-common

############
# containerd
############
echo "=== Install containerd ==="
if ! command -v containerd >/dev/null 2>&1; then
  sudo apt install -y containerd
fi

echo "=== Configure containerd for CRI v1 and systemd cgroup ==="
sudo mkdir -p /etc/containerd
if [ -f /etc/containerd/config.toml ]; then
  sudo mv /etc/containerd/config.toml /etc/containerd/config.toml.bak || true
fi
sudo containerd config default | sudo tee /etc/containerd/config.toml > /dev/null
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml || true
sudo systemctl restart containerd
sudo systemctl enable containerd

echo "containerd status:"
sudo systemctl status containerd --no-pager || true

############
# Kernel modules & sysctl for k8s
############
echo "=== Load kernel modules and sysctl settings required by Kubernetes ==="
sudo tee /etc/modules-load.d/k8s.conf >/dev/null <<'EOF'
br_netfilter
overlay
EOF

sudo modprobe br_netfilter || true
sudo modprobe overlay || true

sudo tee /etc/sysctl.d/k8s.conf >/dev/null <<'EOF'
net.bridge.bridge-nf-call-iptables=1
net.bridge.bridge-nf-call-ip6tables=1
net.ipv4.ip_forward=1
EOF

sudo sysctl --system

############
# Docker (optional) for Free5GC compose
############
echo "=== Install Docker (for docker-compose workloads) ==="
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list
  sudo apt update
  sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
  sudo usermod -aG docker $USER || true
fi

############
# Kubernetes (kubeadm)
############
echo "=== Install Kubernetes (kubeadm, kubelet, kubectl) ==="
if ! command -v kubeadm >/dev/null 2>&1; then
  curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.29/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/k8s.gpg
  echo "deb [signed-by=/etc/apt/keyrings/k8s.gpg] https://pkgs.k8s.io/core:/stable:/v1.29/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list
  sudo apt update
  sudo apt install -y kubelet kubeadm kubectl
  sudo apt-mark hold kubelet kubeadm kubectl
fi

# Ensure swap is off
sudo swapoff -a || true
sudo sed -i '/ swap / s/^/#/' /etc/fstab || true

# Initialize Kubernetes only if not already initialized
if [ ! -f /etc/kubernetes/admin.conf ]; then
  echo "=== Initializing Kubernetes cluster (kubeadm) ==="
  sudo kubeadm init --pod-network-cidr=10.244.0.0/16 --ignore-preflight-errors=NumCPU || true
  mkdir -p $HOME/.kube
  sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
  sudo chown $(id -u):$(id -g) $HOME/.kube/config
else
  echo "Kubernetes appears already initialized."
fi

echo "=== Install Calico CNI ==="
kubectl apply -f https://docs.projectcalico.org/manifests/calico.yaml || true

echo "=== Install Multus CNI ==="
kubectl apply -f https://raw.githubusercontent.com/k8snetworkplumbingwg/multus-cni/master/deployments/multus-daemonset.yml || true

############
# Open5GS Helm (CNF)
############
echo "=== Install Helm ==="
if ! command -v helm >/dev/null 2>&1; then
  curl https://raw.githubusercontent.com/helm/helm/master/scripts/get-helm-3 | bash
fi

echo "=== Deploy Open5GS via Helm (optional) ==="
if ! helm repo list | grep -q open5gs; then
  helm repo add open5gs https://open5gs.github.io/open5gs/
  helm repo update
fi
# Create namespace if not exists
kubectl create namespace open5gs || true
if ! helm ls -n open5gs | grep -q 5gc; then
  helm install 5gc open5gs/open5gs -n open5gs || true
fi

############
# Free5GC (docker-compose) - optional fallback
############
echo "=== Deploy Free5GC via docker-compose (optional) ==="
mkdir -p $HOME/my-telco-cloud/5g-core
if [ ! -d "$HOME/my-telco-cloud/5g-core/free5gc-compose" ]; then
  git clone https://github.com/free5gc/free5gc-compose.git $HOME/my-telco-cloud/5g-core/free5gc-compose || true
fi
cd $HOME/my-telco-cloud/5g-core/free5gc-compose || true
sudo docker compose up -d || true

############
# MicroStack (OpenStack micro) - optional
############
echo "=== Install MicroStack (optional micro OpenStack) ==="
if ! snap list | grep -q microstack; then
  sudo snap install microstack --classic --channel=1.1/stable || true
  sudo microstack init --auto --control || true
else
  echo "microstack already installed"
fi

############
# OSM (Open Source MANO) - optional
############
echo "=== Install OSM (optional MANO) ==="
if ! snap list | grep -q osm; then
  sudo snap install osm --edge --classic || true
else
  echo "OSM snap already present"
fi

echo "=== Finish ==="
echo "Project deployed (some components optional). Review logs above for errors."

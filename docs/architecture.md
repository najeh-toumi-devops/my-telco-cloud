# Architecture

Single-VM Telco Cloud (for testing / lab):
- Host Ubuntu 22.04
  - containerd / docker
  - kubeadm-managed Kubernetes control-plane
    - Calico CNI (pod networking)
    - Multus CNI (multi-NIC for CNFs)
  - Open5GS (Helm chart) deployed in Kubernetes
  - Free5GC (docker-compose) optional local deployment
  - MicroStack (optional micro OpenStack) for NFV testing
  - OSM (optional MANO) as snap

Notes:
- This layout is for development/lab only. Production requires multi-node clusters and dedicated hardware for SR-IOV/DPDK.

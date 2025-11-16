# Troubleshooting

## containerd errors (unknown service runtime.v1.RuntimeService)
- Recreate containerd config:
  sudo rm -f /etc/containerd/config.toml
  sudo containerd config default | sudo tee /etc/containerd/config.toml
  Edit config and set SystemdCgroup = true under the cri.runtime section, then restart containerd.

## br_netfilter missing
- Load module: sudo modprobe br_netfilter
- Persist: add to /etc/modules-load.d/k8s.conf and set sysctl as in the deploy.sh

## kubeadm init fails due to swap
- Disable swap: sudo swapoff -a and comment swap in /etc/fstab

## MicroStack or OSM snap issues
- Snaps require systemd and can take time to start. Use `snap logs <name>` to debug.


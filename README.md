# my-telco-cloud — Guide complet
Ce dépôt installe un laboratoire Telco Cloud minimalisé sur une seule VM Ubuntu 22.04 (Azure). Il vise à fournir un environnement reproductible pour expérimenter des CNF/NF (Open5GS, Free5GC), Kubernetes (kubeadm), et des outils NFV (MicroStack, OSM).

![Résultat d'un déploiement de test](docs/testdeploy.png)
---
## 1) Objectif et périmètre
- Objectif : fournir des scripts idempotents pour provisionner un environnement de test Telco sur une VM (dev/demo).
- Périmètre : single-VM (non production). Les scripts installent et configurent : `containerd`, `kubeadm` (single-node control-plane), CNI (Calico, Multus), Helm + Open5GS (Helm), et options : Free5GC (docker-compose), MicroStack (snap), OSM (snap).

## 2) Structure clé du dépôt
- `deploy.sh` — point d'entrée principal et flux complet d'installation.
- `kubernetes/install-k8s.sh` — helper pour les prérequis K8s.
- `kubernetes/install-open5gs-helm.sh` — exemple d'installation Open5GS via Helm.
- `microstack/install-microstack.sh` — installe MicroStack (snap).
- `osm/install-osm.sh` — installe OSM (snap).
- `docs/` — documentation et images (ex. `docs/testdeploy.png`).

## 3) Prérequis matériels et logiciels
- Machine cible : Ubuntu 22.04 (VM Azure recommandée).
- Ressources conseillées : >= 4 vCPU, >= 16 GB RAM, disque SSD.
- Accès : utilisateur SSH avec `sudo`.

## 4) Quickstart (commande unique)
Se placer sur la VM Ubuntu 22.04 puis :

```bash
git clone <repo-url> my-telco-cloud
cd my-telco-cloud
sudo ./deploy.sh
```

Le script est idempotent et effectue des étapes best-effort pour les composants optionnels.

## 5) Vérifications post-install (smoke checks)
Exécuter ces commandes sur la VM pour valider l'installation :

```bash
# Vérifier containerd
sudo systemctl status containerd --no-pager

# Kubernetes
kubectl get nodes
kubectl get pods -A

# Helm / Open5GS
kubectl get ns open5gs || echo "open5gs namespace absent"
helm ls -n open5gs || true

# Free5GC (si présent)
docker compose -f $HOME/my-telco-cloud/5g-core/free5gc-compose/docker-compose.yml ps || true

# MicroStack / OSM (snaps)
sudo snap list microstack osm || true
```

Notes : `deploy.sh` copie `/etc/kubernetes/admin.conf` dans `$HOME/.kube/config` si nécessaire.

## 6) Composants optionnels et risques
- MicroStack et OSM sont des snaps qui utilisent `systemd` et peuvent entrer en conflit (ressources réseau) avec Kubernetes sur une seule VM. Installer seulement si nécessaire.
- Free5GC est fourni comme alternative Docker Compose si vous préférez éviter Open5GS/Helm.

## 7) Conventions de scripts et recommandations pour les contributeurs
- Tous les scripts d'installation utilisent `set -euo pipefail`. Conservez-le pour la robustesse.
- Beaucoup d'étapes sont protégées par `if ! command -v <outil> ... fi` et des `|| true` pour permettre des exécutions partielles. Respectez ce style pour l'idempotence.
- Ne modifiez pas la section qui écrit `/etc/containerd/config.toml` sans comprendre l'impact : `SystemdCgroup = true` est nécessaire pour Kubernetes.

## 8) Déploiement depuis CI (exemple)
Pour exécuter `deploy.sh` depuis GitHub Actions ou un runner distant via SSH, configurez les secrets `VM_HOST`, `VM_USER`, `SSH_PRIVATE_KEY` (et `SSH_KNOWN_HOSTS` optionnel). Exemple minimal :

```bash
ssh -i ${{ secrets.SSH_PRIVATE_KEY }} ${VM_USER}@${VM_HOST} 'bash -s' < deploy.sh
```

Conseil : en CI, n'exécutez pas systématiquement l'installation complète sur chaque PR. Proposez plutôt :
- un job de vérification (lint / shellcheck) des scripts,
- un job « smoke » distinct déclenché manuellement ou par label pour provisionner un vrai VM.

## 9) Validation automatique recommandée (smoke-test)
Un `smoke-test.sh` non destructif devrait exécuter :
- `sudo systemctl is-active containerd`
- `kubectl get nodes --no-headers`
- `kubectl get pods -A --no-headers`

Si vous voulez, je peux ajouter ce script et un job GitHub Actions léger.

## 10) Dépannage (extraits)
- Échec `kubeadm init` lié au swap :
   - `sudo swapoff -a`
   - commenter la ligne swap dans `/etc/fstab`
- Erreur containerd `unknown service runtime.v1.RuntimeService` :
   - `sudo rm -f /etc/containerd/config.toml`
   - `sudo containerd config default | sudo tee /etc/containerd/config.toml`
   - modifier `SystemdCgroup = true` puis `sudo systemctl restart containerd`
- Module manquant `br_netfilter` :
   - `sudo modprobe br_netfilter`
   - ajouter `br_netfilter` dans `/etc/modules-load.d/k8s.conf`

Consultez `docs/troubleshooting.md` pour plus de scénarios.

## 11) Fichiers à lire en priorité pour modifier le comportement
- `deploy.sh` — workflow complet et ordre d'installation.
- `kubernetes/install-open5gs-helm.sh` — exemple d'ajout d'un CNF via Helm.
- `docs/` — images et explications d'architecture.

---

Souhaitez-vous que j'ajoute :

- un `PULL_REQUEST_TEMPLATE.md` rappelant ces règles ?
- un `smoke-test.sh` non destructif et un job Actions exemple ?
- remplacer ou optimiser `docs/testdeploy.png` ?

Indiquez votre priorité et je l'implémente.
# my-telco-cloud

Projet Telco Cloud minimalisé pour déploiement dans une VM Ubuntu 22.04 (Azure).
Contient scripts pour :
- Kubernetes (kubeadm) + CNI (Calico, Multus)
- Open5GS via Helm (CNF)
- Free5GC via docker-compose (optionnel)
- MicroStack (micro OpenStack, optionnel)
- OSM (Open Source MANO, optionnel)

## Structure
See repository tree for scripts and docs.

## Usage
1. SSH into your Azure VM (Ubuntu 22.04).
2. Clone repo and run:
   ```bash
   sudo ./deploy.sh
   ```
3. For GitHub Actions deployment (CI/CD) configure secrets:
   - `VM_HOST` (ip or hostname of VM)
   - `VM_USER` (username, e.g., ubuntu)
   - `SSH_PRIVATE_KEY` (private key to connect)
   - `SSH_KNOWN_HOSTS` (optional)

## Notes
- The scripts include optional installs (MicroStack, OSM). MicroStack + Kubernetes on same VM may conflict; evaluate for production.
- Use a sufficiently sized VM (>=4 vCPU, >=16GB RAM recommended).

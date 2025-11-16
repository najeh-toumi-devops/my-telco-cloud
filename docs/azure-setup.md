# Azure VM Setup (Ubuntu 22.04)

1. Create a new Virtual Machine using Ubuntu 22.04 LTS.
2. Size recommendation: Standard_D4as_v5 (4 vCPU, 16GB RAM) or larger.
3. OS disk: SSD, >= 128GB recommended.
4. In Networking, allow SSH (port 22). For testing you may open a few extra ports (Grafana, web UIs), but prefer using SSH tunnel.
5. After VM is running, SSH into it and follow README instructions.

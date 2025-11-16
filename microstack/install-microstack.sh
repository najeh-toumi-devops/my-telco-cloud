#!/bin/bash
set -euo pipefail
echo "Install MicroStack (micro OpenStack)"
sudo snap install microstack --classic --channel=1.1/stable
sudo microstack init --auto --control

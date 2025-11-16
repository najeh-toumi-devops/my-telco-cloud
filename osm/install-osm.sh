#!/bin/bash
set -euo pipefail
echo "Install OSM (Open Source MANO)"
sudo snap install osm --edge --classic
echo "After installation use: osm status"

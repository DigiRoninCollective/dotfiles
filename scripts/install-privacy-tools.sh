#!/usr/bin/env bash
# install-privacy-tools.sh
# Installs nyx, mat2 (metadata cleaner), and OnionShare

set -euo pipefail

GREEN='\033[0;32m'
NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $1"; }

log "Installing Nyx (Tor monitor)..."
sudo apt install -y nyx

log "Installing mat2 (metadata cleaner)..."
sudo apt install -y mat2

log "Installing OnionShare..."
sudo apt install -y onionshare

log "All done. Usage:"
echo ""
echo "  nyx                          — live Tor circuit monitor"
echo "  mat2 --inplace file.pdf      — strip metadata from file"
echo "  mat2 --check file.pdf        — check what metadata exists"
echo "  onionshare file.txt          — share file over .onion"
echo "  onionshare --receive         — receive files over .onion"

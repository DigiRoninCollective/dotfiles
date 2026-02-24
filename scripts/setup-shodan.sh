#!/usr/bin/env bash
# setup-shodan.sh
# Installs Shodan CLI, initializes with API key, and scans your public IP

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

if [ -z "${1:-}" ]; then
    echo "Usage: bash setup-shodan.sh YOUR_API_KEY"
    exit 1
fi

API_KEY="$1"

log "Installing Shodan CLI..."
pip3 install shodan --break-system-packages

log "Initializing Shodan with API key..."
shodan init "$API_KEY"

log "Getting your public IP..."
PUBLIC_IP=$(curl -s https://ipinfo.io/ip)
log "Public IP: $PUBLIC_IP"

log "Scanning your IP on Shodan..."
shodan host "$PUBLIC_IP"

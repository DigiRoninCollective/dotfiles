#!/usr/bin/env bash
# launch-browsers.sh
# Launches Brave (clearnet) and Tor Browser (dark/anon) simultaneously

GREEN='\033[0;32m'
NC='\033[0m'

log() { echo -e "${GREEN}[+]${NC} $1"; }

log "Launching Brave..."
brave-browser &>/dev/null &

log "Launching Tor Browser..."
torbrowser-launcher &>/dev/null &

log "Both browsers launching — clear on Brave, dark on Tor."

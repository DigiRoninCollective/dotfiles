#!/usr/bin/env bash
# add-tor-bridges.sh
# Adds obfs4 bridges to torrc and verifies Tor circuit
# Usage: bash add-tor-bridges.sh

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[x]${NC} $1"; }

BRIDGES=(
    "Bridge obfs4 84.174.248.81:512 B2C717B2D1CF4E6F3D05E998C936EAEC4E7DC706 cert=xQ1KEMVmT8XZQHF3X2qZpfJic2di8SAiblx1fwLh1l9kw/RNI+wnxILgAy7zcQ2Mbl95UA iat-mode=0"
    "Bridge obfs4 172.82.64.66:443 D8B86CCA6A0C73C486AD7EC4A9A90C086817804C cert=cP+yBpR35yi/g1rACmr2lb/D2ne0phAaQO4S+YEndl0+uBtZ2cOnuI0NZpQYmfYvJ7DERQ iat-mode=0"
)

log "Adding bridges to torrc..."
for bridge in "${BRIDGES[@]}"; do
    if grep -qF "$bridge" /etc/tor/torrc 2>/dev/null; then
        warn "Already present: ${bridge:0:40}..."
    else
        echo "$bridge" | sudo tee -a /etc/tor/torrc > /dev/null
        log "Added: ${bridge:0:40}..."
    fi
done

log "Restarting Tor..."
sudo systemctl restart tor

log "Waiting for circuit to establish..."
sleep 5

log "Testing Tor circuit..."
RESPONSE=$(curl -s --socks5-hostname 127.0.0.1:9050 --max-time 15 https://check.torproject.org/api/ip 2>/dev/null || echo "")

if echo "$RESPONSE" | grep -q '"IsTor":true'; then
    IP=$(echo "$RESPONSE" | grep -o '"IP":"[^"]*"' | cut -d'"' -f4)
    log "Tor circuit ACTIVE — exit IP: $IP"
else
    err "Circuit not confirmed. Check logs:"
    echo "  sudo journalctl -u tor -n 50"
fi

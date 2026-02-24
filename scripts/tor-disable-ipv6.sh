#!/usr/bin/env bash
# tor-disable-ipv6.sh
# Forces Tor to IPv4-only to prevent IPv6 leaks from phone proxy

set -euo pipefail

GREEN='\033[0;32m'
NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $1"; }

TORRC="/etc/tor/torrc"

log "Removing any existing IPv6 block..."
sudo sed -i '/# --- ipv6 lock ---/,/# --- end ipv6 lock ---/d' "$TORRC"

log "Adding IPv4-only config..."
sudo tee -a "$TORRC" > /dev/null <<'EOF'

# --- ipv6 lock ---
ClientUseIPv6 0
ClientPreferIPv6ORPort 0
# --- end ipv6 lock ---
EOF

log "Restarting Tor..."
sudo systemctl restart tor

log "Done — Tor is now IPv4-only."

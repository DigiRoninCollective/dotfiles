#!/usr/bin/env bash
# fix-tor-dns.sh
# Fixes Tor transparent proxy and DNS for Tailscale exit node routing
# - Binds TransPort and DNSPort to all interfaces
# - Disables systemd-resolved conflict on port 53

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

TORRC="/etc/tor/torrc"

log "Updating Tor transparent proxy to listen on all interfaces..."
sudo sed -i '/# --- transparent proxy ---/,/# --- end transparent proxy ---/d' "$TORRC"

sudo tee -a "$TORRC" > /dev/null <<'EOF'

# --- transparent proxy ---
TransPort 0.0.0.0:9040
DNSPort 0.0.0.0:5353
# --- end transparent proxy ---
EOF

log "Disabling systemd-resolved (conflicts with Tor DNS)..."
sudo systemctl stop systemd-resolved
sudo systemctl disable systemd-resolved
echo "nameserver 127.0.0.1" | sudo tee /etc/resolv.conf > /dev/null

log "Restarting Tor..."
sudo systemctl restart tor
sleep 3

log "Verifying ports..."
echo ""
echo "TransPort (9040):"
sudo ss -tlnp | grep 9040 || warn "9040 not listening"
echo ""
echo "DNSPort (5353):"
sudo ss -ulnp | grep 5353 || warn "5353 not listening"

log "Testing Tor circuit..."
RESULT=$(curl -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip 2>/dev/null || echo "")
if echo "$RESULT" | grep -q '"IsTor":true'; then
    IP=$(echo "$RESULT" | grep -o '"IP":"[^"]*"' | cut -d'"' -f4)
    log "Tor ACTIVE — exit IP: $IP"
else
    warn "Tor check failed — run: sudo journalctl -u tor -n 30"
fi

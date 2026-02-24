#!/usr/bin/env bash
# tor-phone-proxy.sh
# Exposes Tor SOCKS5 proxy on Tailscale interface so your phone can
# route through ghostblade's Tor and access .onion sites
#
# Phone setup after running this:
#   iOS/Android WiFi → Manual Proxy → Host: 100.106.21.14 → Port: 9050

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[x]${NC} $1"; }

TAILSCALE_IP="100.106.21.14"
SOCKS_PORT="9050"
TORRC="/etc/tor/torrc"

log "Configuring Tor to listen on Tailscale interface ($TAILSCALE_IP:$SOCKS_PORT)..."

# Remove any existing SocksPort lines we added
sudo sed -i '/# --- phone proxy ---/,/# --- end phone proxy ---/d' "$TORRC"

# Append new config block
sudo tee -a "$TORRC" > /dev/null <<EOF

# --- phone proxy ---
SocksPort 127.0.0.1:$SOCKS_PORT
SocksPort $TAILSCALE_IP:$SOCKS_PORT
ClientUseIPv6 0
ClientPreferIPv6ORPort 0
# --- end phone proxy ---
EOF

log "Opening port $SOCKS_PORT on Tailscale interface via ufw..."
sudo ufw allow in on tailscale0 to any port "$SOCKS_PORT" proto tcp comment "Tor SOCKS5 phone proxy"

log "Restarting Tor..."
sudo systemctl restart tor
sleep 3

log "Verifying Tor is listening on Tailscale IP..."
if ss -tlnp | grep -q "$TAILSCALE_IP:$SOCKS_PORT"; then
    log "SOCKS5 proxy live on $TAILSCALE_IP:$SOCKS_PORT"
else
    warn "Port not detected yet — may still be starting. Check: ss -tlnp | grep $SOCKS_PORT"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " Phone proxy setup:"
echo "  Host: $TAILSCALE_IP"
echo "  Port: $SOCKS_PORT"
echo "  Type: SOCKS5"
echo ""
echo " iOS:     Settings → WiFi → (i) → Configure Proxy → Manual"
echo " Android: Settings → WiFi → long press → Modify → Proxy Manual"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

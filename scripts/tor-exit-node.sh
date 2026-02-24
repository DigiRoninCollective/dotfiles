#!/usr/bin/env bash
# tor-exit-node.sh
# Routes all Tailscale exit node traffic through Tor using iptables
# Phone → Tailscale → ghostblade → Tor → internet

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

TRANS_PORT=9040
DNS_PORT=5353
TOR_UID=$(id -u debian-tor 2>/dev/null || id -u tor 2>/dev/null)

log "Configuring Tor transparent proxy..."
sudo tee -a /etc/tor/torrc > /dev/null <<EOF

# --- transparent proxy ---
TransPort $TRANS_PORT
DNSPort $DNS_PORT
# --- end transparent proxy ---
EOF

log "Restarting Tor..."
sudo systemctl restart tor
sleep 2

log "Setting up iptables rules..."

# Flush existing NAT rules
sudo iptables -t nat -F

# Don't redirect Tor's own traffic
sudo iptables -t nat -A OUTPUT -m owner --uid-owner "$TOR_UID" -j RETURN

# Redirect DNS to Tor
sudo iptables -t nat -A PREROUTING -i tailscale0 -p udp --dport 53 -j REDIRECT --to-ports $DNS_PORT

# Redirect all TCP traffic to Tor transparent proxy
sudo iptables -t nat -A PREROUTING -i tailscale0 -p tcp --syn -j REDIRECT --to-ports $TRANS_PORT

log "Saving iptables rules..."
sudo apt install -y iptables-persistent -q
sudo netfilter-persistent save

log "Testing Tor circuit..."
sleep 2
RESULT=$(curl -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip 2>/dev/null || echo "")
if echo "$RESULT" | grep -q '"IsTor":true'; then
    IP=$(echo "$RESULT" | grep -o '"IP":"[^"]*"' | cut -d'"' -f4)
    log "Tor routing ACTIVE — exit IP: $IP"
else
    warn "Tor check inconclusive — check: sudo journalctl -u tor -n 20"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " All phone traffic now routes:"
echo " Phone → Tailscale → ghostblade → Tor → internet"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

#!/usr/bin/env bash
# tor-brave-setup.sh
# Installs Tor + obfs4, Tor Browser, and Brave on Ubuntu/Debian
# Run with: bash tor-brave-setup.sh
# After running: visit https://bridges.torproject.org to get obfs4 bridges

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

# Must run as regular user (will sudo when needed)
if [[ "$EUID" -eq 0 ]]; then
    echo "Run as your regular user, not root. Script will sudo when needed."
    exit 1
fi

log "Updating package lists..."
sudo apt update && sudo apt upgrade -y

log "Installing Tor + obfs4proxy..."
sudo apt install -y tor obfs4proxy torbrowser-launcher

log "Stopping Tor to configure..."
sudo systemctl stop tor

log "Backing up torrc..."
sudo cp /etc/tor/torrc /etc/tor/torrc.bak

log "Writing torrc with obfs4 transport enabled..."
sudo tee -a /etc/tor/torrc > /dev/null <<'EOF'

# --- zkronin privacy setup ---
UseBridges 1
ClientTransportPlugin obfs4 exec /usr/bin/obfs4proxy
# Add your bridge lines below after visiting https://bridges.torproject.org
# Bridge obfs4 <ip>:<port> <fingerprint> cert=<cert> iat-mode=0
EOF

log "Starting and enabling Tor..."
sudo systemctl start tor
sudo systemctl enable tor

log "Installing Brave browser..."
sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
    https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg

echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg arch=amd64] \
https://brave-browser-apt-release.s3.brave.com/ stable main" | \
    sudo tee /etc/apt/sources.list.d/brave-browser-release.list > /dev/null

sudo apt update && sudo apt install -y brave-browser

log "Verifying Tor is running..."
sudo systemctl status tor --no-pager -l

log "Testing Tor circuit..."
sleep 3
if curl -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip | grep -q '"IsTor":true'; then
    log "Tor circuit ACTIVE"
else
    warn "Tor circuit not confirmed — may need bridges. Check: sudo journalctl -u tor -n 50"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " NEXT STEP — Add bridges:"
echo "  1. Visit: https://bridges.torproject.org"
echo "  2. Select obfs4"
echo "  3. Copy the bridge lines"
echo "  4. Run: sudo nano /etc/tor/torrc"
echo "  5. Paste bridges, then: sudo systemctl restart tor"
echo ""
echo " Launch Tor Browser: torbrowser-launcher"
echo " Launch Brave:       brave-browser"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

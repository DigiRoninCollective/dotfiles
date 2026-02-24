#!/usr/bin/env bash
# harden-ssh.sh
# Disables SSH password auth — key-only login from this point on
# IMPORTANT: Make sure your SSH key is in ~/.ssh/authorized_keys before running

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[x]${NC} $1"; }

# Safety check — verify authorized_keys exists and has content
if [[ ! -s "$HOME/.ssh/authorized_keys" ]]; then
    err "No authorized_keys found at ~/.ssh/authorized_keys"
    err "Add your SSH public key first or you will be locked out!"
    exit 1
fi

log "Found authorized_keys — proceeding..."
log "Keys authorized for login:"
cat "$HOME/.ssh/authorized_keys"
echo ""

read -rp "Are these correct? You will lose password SSH access. (yes/no): " confirm
if [[ "$confirm" != "yes" ]]; then
    warn "Aborted."
    exit 0
fi

log "Backing up sshd_config..."
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak

log "Hardening SSH config..."
sudo tee /etc/ssh/sshd_config.d/99-hardened.conf > /dev/null <<'EOF'
# zkronin hardened SSH config
PasswordAuthentication no
PubkeyAuthentication yes
PermitRootLogin no
AuthenticationMethods publickey
MaxAuthTries 3
ClientAliveInterval 300
ClientAliveCountMax 2
EOF

log "Reloading SSH daemon..."
sudo systemctl reload ssh || sudo systemctl reload sshd

log "SSH hardened — password login disabled."
warn "Test your key login in a NEW terminal before closing this session!"

#!/usr/bin/env bash
# add-gpg-to-github.sh
# Adds GPG public key to GitHub accounts via gh CLI
# Usage: bash add-gpg-to-github.sh

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

KEY_ID="B029D309EE42F299"
OUTFILE="/tmp/gpg-public.asc"

log "Exporting GPG public key..."
gpg --armor --export "$KEY_ID" > "$OUTFILE"

log "Adding GPG key to zkronin GitHub account..."
gh gpg-key add "$OUTFILE" --title "ghostblade-zkronin" 2>&1 && log "Added to zkronin" || warn "Failed for zkronin — may already exist"

log "Cleaning up..."
rm -f "$OUTFILE"

log "Done. Configure git to sign commits:"
echo ""
echo "  git config --global user.signingkey $KEY_ID"
echo "  git config --global commit.gpgsign true"

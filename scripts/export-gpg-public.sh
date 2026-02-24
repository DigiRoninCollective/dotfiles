#!/usr/bin/env bash
# export-gpg-public.sh
# Exports GPG public key to ~/keys/ for transfer to GitHub

set -euo pipefail

GREEN='\033[0;32m'
NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $1"; }

KEY_ID="B029D309EE42F299"
OUTDIR="$HOME/keys"
OUTFILE="$OUTDIR/gpg-public.asc"

mkdir -p "$OUTDIR"

log "Exporting GPG public key $KEY_ID..."
gpg --armor --export "$KEY_ID" > "$OUTFILE"

log "Saved to $OUTFILE"
log "Grab it via SFTP and paste into:"
echo ""
echo "  GitHub → Settings → SSH and GPG keys → New GPG key"
echo ""
echo "  Add to BOTH accounts:"
echo "  - github.com/zkronin"
echo "  - github.com/DigiRoninCollective"

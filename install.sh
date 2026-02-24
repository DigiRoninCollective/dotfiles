#!/usr/bin/env bash
# ghostblade dotfiles bootstrap
# Run after fresh OS install to restore dev environment

set -euo pipefail
GREEN='\033[0;32m'; NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $1"; }

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log "Installing Claude Code skills..."
mkdir -p ~/.claude/skills
cp -r "$DOTFILES_DIR/skills/"* ~/.claude/skills/

log "Installing toolkit scripts..."
mkdir -p ~/projects/toolkit/scripts
cp "$DOTFILES_DIR/scripts/"* ~/projects/toolkit/scripts/
chmod +x ~/projects/toolkit/scripts/*.sh 2>/dev/null || true

log "Done. Restore SSH config manually from config/sshd-hardened.conf"
log "Restore GPG key with: gpg --import your-key.asc"

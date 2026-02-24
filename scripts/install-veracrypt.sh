#!/usr/bin/env bash
# install-veracrypt.sh
# Downloads and installs VeraCrypt on Ubuntu

set -euo pipefail

GREEN='\033[0;32m'
NC='\033[0m'
log() { echo -e "${GREEN}[+]${NC} $1"; }

VERSION="1.26.7"
DEB="veracrypt-${VERSION}-Ubuntu-24.04-amd64.deb"
URL="https://launchpad.net/veracrypt/trunk/${VERSION}/+download/${DEB}"

log "Downloading VeraCrypt ${VERSION}..."
wget -q --show-progress "$URL" -O /tmp/veracrypt.deb

log "Installing..."
sudo apt install -y /tmp/veracrypt.deb

log "Cleaning up..."
rm /tmp/veracrypt.deb

log "Done — VeraCrypt installed."
veracrypt --version

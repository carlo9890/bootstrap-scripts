#!/bin/bash
set -euo pipefail

# Main setup script
# Uses login.sh to authenticate, clones/updates setup repo, and runs distro-specific setup

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXPECTED_USER="carlo9890"
SETUP_REPO="https://github.com/carlo9890/setup"
SETUP_DIR="$HOME/setup"

# Check if gh is installed
if ! command -v gh &> /dev/null; then
    echo "ERROR: GitHub CLI (gh) is not installed."
    echo "Please run the appropriate init script for your distro first:"
    echo "    ./init-debian.sh  (for Debian/Ubuntu)"
    echo "    ./init-arch.sh    (for Arch Linux)"
    echo "    ./init-fedora.sh  (for Fedora)"
    exit 1
fi

# Run login.sh to authenticate with GitHub using pass
echo "==> Running login.sh to authenticate with GitHub..."
if [[ -f "$SCRIPT_DIR/login.sh" ]]; then
    bash "$SCRIPT_DIR/login.sh"
else
    echo "ERROR: login.sh not found at $SCRIPT_DIR/login.sh"
    echo "Please ensure login.sh is in the same directory as setup.sh"
    exit 1
fi

# Verify the logged in user is carlo9890
LOGGED_USER=$(gh api user --jq '.login')
if [[ "$LOGGED_USER" != "$EXPECTED_USER" ]]; then
    echo "ERROR: You are logged in as '$LOGGED_USER', but expected '$EXPECTED_USER'."
    exit 1
fi

echo "==> Logged in as $EXPECTED_USER"

# Clone or update the setup repository
if [[ -d "$SETUP_DIR" ]]; then
    echo "==> Setup directory exists, pulling latest changes..."
    git -C "$SETUP_DIR" pull
else
    echo "==> Cloning setup repository..."
    git clone "$SETUP_REPO" "$SETUP_DIR"
fi

echo "==> Setup repository ready at $SETUP_DIR"

# Run install.sh from the setup repository
INSTALL_SCRIPT="$SETUP_DIR/install.sh"
if [[ ! -f "$INSTALL_SCRIPT" ]]; then
    echo "ERROR: install.sh not found in $SETUP_DIR"
    echo "Please ensure the setup repository contains an install.sh script."
    exit 1
fi

echo "==> Running install.sh..."
bash "$INSTALL_SCRIPT"

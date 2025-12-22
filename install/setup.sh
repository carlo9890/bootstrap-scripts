#!/bin/bash
set -euo pipefail

# Setup script
# Clones/updates the private setup repo and runs its install.sh

EXPECTED_USER="carlo9890"
SETUP_REPO="https://github.com/carlo9890/setup"
SETUP_DIR="$HOME/setup"

# Check if gh is installed
if ! command -v gh &> /dev/null; then
    echo "ERROR: GitHub CLI (gh) is not installed."
    echo "Please run init.sh first."
    exit 1
fi

# Check if user is logged in with gh
if ! gh auth status &> /dev/null; then
    echo "ERROR: You are not logged in to GitHub CLI."
    echo "Please run login.sh first."
    exit 1
fi

# Verify the logged in user is carlo9890
LOGGED_USER=$(gh api user --jq '.login')
if [[ "$LOGGED_USER" != "$EXPECTED_USER" ]]; then
    echo "ERROR: You are logged in as '$LOGGED_USER', but expected '$EXPECTED_USER'."
    exit 1
fi

echo "==> Logged in as $EXPECTED_USER"

# Configure git to use gh for authentication
echo "==> Configuring git to use GitHub CLI for authentication..."
gh auth setup-git

# Clone or update the setup repository
if [[ -d "$SETUP_DIR" ]]; then
    echo "==> Setup directory exists, pulling latest changes..."
    git -C "$SETUP_DIR" pull
else
    echo "==> Cloning setup repository..."
    gh repo clone "$EXPECTED_USER/setup" "$SETUP_DIR"
fi

echo "==> Setup repository ready at $SETUP_DIR"

# Run install.sh from the setup repository
INSTALL_SCRIPT="$SETUP_DIR/install.sh"
if [[ ! -f "$INSTALL_SCRIPT" ]]; then
    echo "ERROR: install.sh not found in $SETUP_DIR"
    echo "Please ensure the setup repository contains an install.sh script."
    exit 1
fi

echo "==> Running install.sh from setup repository..."
bash "$INSTALL_SCRIPT"

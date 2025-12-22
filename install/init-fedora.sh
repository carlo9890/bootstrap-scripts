#!/bin/bash
set -euo pipefail

# Bootstrap script for Fedora-based systems
# Installs Google Chrome, GitHub CLI, and essential packages

echo "==> Updating package lists..."
sudo dnf check-update || true
echo ""

echo "==> Installing base packages..."
sudo dnf install -y \
    curl \
    git \
    openssh-server \
    gh \
    pass \
    gnupg2

if command -v google-chrome-stable &> /dev/null; then
    echo "==> Google Chrome is already installed, skipping..."
else
    echo "==> Adding Google Chrome repository..."
    sudo dnf install -y fedora-workstation-repositories
    # DNF5 (Fedora 41+) uses different syntax than DNF4
    if dnf config-manager setopt --help &> /dev/null; then
        sudo dnf config-manager setopt google-chrome.enabled=1
    else
        sudo dnf config-manager --set-enabled google-chrome
    fi

    echo "==> Installing Google Chrome..."
    sudo dnf install -y google-chrome-stable
fi

echo "==> Done! Installed packages:"
echo "    - curl"
echo "    - git"
echo "    - openssh-server"
echo "    - gh"
echo "    - pass"
echo "    - gnupg2"
echo "    - google-chrome-stable"

#!/bin/bash
set -euo pipefail

# Bootstrap script for Debian-based systems
# Installs Google Chrome, GitHub CLI, and essential packages

echo "==> Updating package lists..."
sudo apt-get update

echo "==> Installing base packages..."
sudo apt-get install -y \
    curl \
    git \
    openssh-server \
    pass \
    gnupg

if command -v gh &> /dev/null; then
    echo "==> GitHub CLI is already installed, skipping..."
else
    echo "==> Installing GitHub CLI..."
    sudo mkdir -p -m 755 /etc/apt/keyrings
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
    sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y gh
fi

if command -v google-chrome &> /dev/null; then
    echo "==> Google Chrome is already installed, skipping..."
else
    echo "==> Downloading Google Chrome..."
    CHROME_DEB="/tmp/google-chrome-stable.deb"
    curl -fsSL -o "$CHROME_DEB" \
        "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb"

    echo "==> Installing Google Chrome..."
    sudo apt-get install -y "$CHROME_DEB"

    echo "==> Cleaning up..."
    rm -f "$CHROME_DEB"
fi

echo "==> Done! Installed packages:"
echo "    - curl"
echo "    - git"
echo "    - openssh-server"
echo "    - pass"
echo "    - gnupg"
echo "    - gh"
echo "    - google-chrome-stable"

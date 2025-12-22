#!/bin/bash
set -euo pipefail

# Bootstrap script for Arch-based systems
# Installs Google Chrome, GitHub CLI, and essential packages

echo "==> Updating package lists..."
sudo pacman -Sy

echo "==> Installing base packages..."
sudo pacman -S --noconfirm --needed \
    curl \
    git \
    openssh \
    github-cli \
    pass \
    gnupg

if command -v google-chrome-stable &> /dev/null; then
    echo "==> Google Chrome is already installed, skipping..."
else
    echo "==> Installing Google Chrome from AUR..."
    if command -v yay &> /dev/null; then
        yay -S --noconfirm --needed google-chrome
    elif command -v paru &> /dev/null; then
        paru -S --noconfirm --needed google-chrome
    else
        echo "==> No AUR helper found, installing yay..."
        sudo pacman -S --noconfirm --needed base-devel
        git clone https://aur.archlinux.org/yay.git /tmp/yay
        cd /tmp/yay
        makepkg -si --noconfirm
        cd -
        rm -rf /tmp/yay
        yay -S --noconfirm --needed google-chrome
    fi
fi

echo "==> Done! Installed packages:"
echo "    - curl"
echo "    - git"
echo "    - openssh"
echo "    - github-cli"
echo "    - pass"
echo "    - gnupg"
echo "    - google-chrome"

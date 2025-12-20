#!/bin/bash
set -euo pipefail

# Login script for GitHub authentication using pass
# Uses GPG-encrypted password store to retrieve GitHub credentials
#
# Prerequisites:
# - pass and gnupg must be installed (run init-*.sh first)
# - GPG private key must be available (e.g., from USB stick)
# - Password store must be initialized with github/carlo9890 entry

GITHUB_USER="carlo9890"
PASS_ENTRY="github/$GITHUB_USER"
REQUIRED_GPG_KEY="9E8A8665CCEA08DDDF0BDB2959D3E4D4A1FED0A4"

echo "==> GitHub Login Script"
echo "    This script retrieves GitHub credentials from pass and logs in via gh CLI"
echo ""

# Check if pass is installed
if ! command -v pass &> /dev/null; then
    echo "ERROR: pass is not installed."
    echo "Please run the appropriate init script for your distro first:"
    echo "    ./init-debian.sh  (for Debian/Ubuntu)"
    echo "    ./init-arch.sh    (for Arch Linux)"
    echo "    ./init-fedora.sh  (for Fedora)"
    exit 1
fi

# Check if gh is installed
if ! command -v gh &> /dev/null; then
    echo "ERROR: GitHub CLI (gh) is not installed."
    echo "Please run the appropriate init script for your distro first."
    exit 1
fi

# Check if the required GPG key is available
if ! gpg --list-secret-keys "$REQUIRED_GPG_KEY" &> /dev/null; then
    echo "ERROR: Required GPG key not found: $REQUIRED_GPG_KEY"
    echo ""
    echo "Please import the GPG private key first:"
    echo "    gpg --import /path/to/your/private-key.asc"
    echo ""
    echo "If your key is on a USB stick, mount it and run:"
    echo "    gpg --import /mnt/usb/private-key.asc"
    echo ""
    echo "Available secret keys:"
    gpg --list-secret-keys --keyid-format LONG 2>/dev/null || echo "    (none)"
    exit 1
fi

# Check if password store exists
if [[ ! -d "$HOME/.password-store" ]]; then
    echo "ERROR: Password store not found at $HOME/.password-store"
    echo "Please clone or copy your password store first:"
    echo "    git clone <your-password-store-repo> $HOME/.password-store"
    exit 1
fi

# Check if the GitHub password entry exists
if ! pass show "$PASS_ENTRY" &> /dev/null; then
    echo "ERROR: Password entry '$PASS_ENTRY' not found in pass."
    echo "Available entries:"
    pass list
    exit 1
fi

echo "==> Retrieving GitHub token from pass..."
GITHUB_TOKEN=$(pass show "$PASS_ENTRY")

# Check if already logged in as the correct user
ACTIVE_USER=$(gh api user --jq '.login' 2>/dev/null || echo "")

if [[ "$ACTIVE_USER" == "$GITHUB_USER" ]]; then
    echo "==> Already logged in as $GITHUB_USER"
    exit 0
fi

# Check if carlo9890 is already authenticated (but not active)
if gh auth status --hostname github.com 2>&1 | grep -q "$GITHUB_USER"; then
    echo "==> Switching active user to $GITHUB_USER..."
    gh auth switch --user "$GITHUB_USER"
    echo "==> Switched to $GITHUB_USER"
    exit 0
fi

# Need to login with token
echo "==> Logging in to GitHub as $GITHUB_USER..."
echo "$GITHUB_TOKEN" | gh auth login --with-token

# Verify login
if gh auth status &> /dev/null; then
    LOGGED_USER=$(gh api user --jq '.login')
    if [[ "$LOGGED_USER" == "$GITHUB_USER" ]]; then
        echo "==> Successfully logged in as $GITHUB_USER"
    else
        echo "ERROR: Logged in as '$LOGGED_USER' instead of '$GITHUB_USER'"
        exit 1
    fi
else
    echo "ERROR: Login failed"
    exit 1
fi

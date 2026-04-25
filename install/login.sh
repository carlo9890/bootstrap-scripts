#!/bin/bash
set -euo pipefail

# Login script for GitHub authentication using pass
# Uses GPG-encrypted password store to retrieve GitHub credentials
#
# Prerequisites:
# - pass and gnupg must be installed (run init-*.sh first)
# - GPG private key must be available (e.g., from USB stick)
# - Password store must be initialized with github/$GITHUB_USER entry

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../.env"

# Use local pass-store from this repository
export PASSWORD_STORE_DIR="$SCRIPT_DIR/../pass-store"

PASS_ENTRY="github/$GITHUB_USER"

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
if ! gpg --list-secret-keys "$GPG_KEY_ID" &> /dev/null; then
    echo "==> GPG key not found, running import-key.sh..."
    echo "    Make sure your key archive is in one of the default locations:"
    echo "    - A mounted USB stick (/media, /run/media, /mnt)"
    echo "    - Your Downloads folder (~/Downloads)"
    echo ""
    bash "$SCRIPT_DIR/../import-key.sh"
fi

# Verify key is now available after import attempt
if ! gpg --list-secret-keys "$GPG_KEY_ID" &> /dev/null; then
    echo "ERROR: GPG key still not available after import attempt."
    exit 1
fi

# Check if password store exists
if [[ ! -d "$PASSWORD_STORE_DIR" ]]; then
    echo "ERROR: Password store not found at $PASSWORD_STORE_DIR"
    exit 1
fi

# Check if the GitHub password entry exists and can be decrypted
PASS_OUTPUT=$(pass show "$PASS_ENTRY" 2>&1) || {
    echo "ERROR: Password entry '$PASS_ENTRY' not found in pass."
    echo "Available entries:"
    pass list
    echo ""
    echo "Debug info:"
    echo "  PASSWORD_STORE_DIR=$PASSWORD_STORE_DIR"
    echo "  Expected file: $PASSWORD_STORE_DIR/$PASS_ENTRY.gpg"
    if [[ -f "$PASSWORD_STORE_DIR/$PASS_ENTRY.gpg" ]]; then
        echo "  File exists: yes"
        echo "  GPG error output: $PASS_OUTPUT"
    else
        echo "  File exists: no"
    fi
    exit 1
}

echo "==> Retrieving GitHub token from pass..."
GITHUB_TOKEN="$PASS_OUTPUT"

# Validate token before attempting login
echo "==> Validating GitHub token..."
API_RESPONSE=$(curl -s -H "Authorization: token $GITHUB_TOKEN" https://api.github.com/user)
TOKEN_USER=$(echo "$API_RESPONSE" | sed -n 's/.*"login"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')

if [[ -z "$TOKEN_USER" ]]; then
    echo "ERROR: Invalid or expired GitHub token."
    echo ""
    echo "GitHub API response:"
    echo "$API_RESPONSE"
    echo ""
    echo "Please generate a new token at: https://github.com/settings/tokens"
    echo "Required scopes: repo, read:org, workflow"
    echo ""
    echo "Then update the pass entry:"
    echo "    ./pass.sh insert -f $PASS_ENTRY"
    exit 1
fi

if [[ "$TOKEN_USER" != "$GITHUB_USER" ]]; then
    echo "ERROR: Token belongs to '$TOKEN_USER', expected '$GITHUB_USER'"
    echo ""
    echo "Update the pass entry with a token for the correct user:"
    echo "    ./pass.sh insert -f $PASS_ENTRY"
    exit 1
fi

echo "    Token is valid for user: $TOKEN_USER"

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

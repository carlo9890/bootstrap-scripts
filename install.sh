#!/bin/bash
set -euo pipefail

# Main installation script
# Orchestrates the complete system setup:
# 1. init.sh   - Install base packages (git, openssh, gh, chrome)
# 2. login.sh  - Authenticate with GitHub
# 3. setup.sh  - Clone private setup repo and run its install.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="$SCRIPT_DIR/install"

echo "=========================================="
echo "  Bootstrap Installation Script"
echo "=========================================="
echo ""

# Step 1: Initialize system with base packages
echo "==> Step 1/3: Initializing system..."
bash "$INSTALL_DIR/init.sh"
echo ""

# Step 2: Login to GitHub
echo "==> Step 2/3: Authenticating with GitHub..."
bash "$INSTALL_DIR/login.sh"
echo ""

# Step 3: Run setup (clone repo and run its install.sh)
echo "==> Step 3/3: Running setup..."
bash "$INSTALL_DIR/setup.sh"
echo ""

echo "=========================================="
echo "  Installation completed successfully!"
echo "=========================================="

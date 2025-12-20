#!/bin/bash
set -euo pipefail

# Init script - detects OS and delegates to the appropriate init script
# Installs base packages: git, openssh-server, gh, Google Chrome

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Detecting operating system..."

# Detect the OS
if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    OS_ID="$ID"
    OS_ID_LIKE="${ID_LIKE:-}"
else
    echo "ERROR: Cannot detect operating system (/etc/os-release not found)"
    exit 1
fi

echo "==> Detected: $OS_ID"

# Delegate to the appropriate init script
case "$OS_ID" in
    arch|manjaro|endeavouros)
        echo "==> Running init-arch.sh..."
        bash "$SCRIPT_DIR/init-arch.sh"
        ;;
    debian|ubuntu|linuxmint|pop)
        echo "==> Running init-debian.sh..."
        bash "$SCRIPT_DIR/init-debian.sh"
        ;;
    fedora|rhel|centos|rocky|almalinux)
        echo "==> Running init-fedora.sh..."
        bash "$SCRIPT_DIR/init-fedora.sh"
        ;;
    *)
        # Check ID_LIKE for derivatives
        if [[ "$OS_ID_LIKE" == *"arch"* ]]; then
            echo "==> Detected Arch-based system, running init-arch.sh..."
            bash "$SCRIPT_DIR/init-arch.sh"
        elif [[ "$OS_ID_LIKE" == *"debian"* ]] || [[ "$OS_ID_LIKE" == *"ubuntu"* ]]; then
            echo "==> Detected Debian-based system, running init-debian.sh..."
            bash "$SCRIPT_DIR/init-debian.sh"
        elif [[ "$OS_ID_LIKE" == *"fedora"* ]] || [[ "$OS_ID_LIKE" == *"rhel"* ]]; then
            echo "==> Detected Fedora-based system, running init-fedora.sh..."
            bash "$SCRIPT_DIR/init-fedora.sh"
        else
            echo "ERROR: Unsupported operating system: $OS_ID"
            echo "Supported systems:"
            echo "    - Arch Linux (and derivatives: Manjaro, EndeavourOS)"
            echo "    - Debian (and derivatives: Ubuntu, Linux Mint, Pop!_OS)"
            echo "    - Fedora (and derivatives: RHEL, CentOS, Rocky, AlmaLinux)"
            exit 1
        fi
        ;;
esac

echo "==> Init completed successfully"

#!/bin/bash
set -euo pipefail

# Export GPG master key for backup
# Exports private key, public key, and ownertrust as a single tar.gz archive

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/.env"

ARCHIVE_NAME="gpg-key-backup.tar.gz"

usage() {
    echo "Usage: $0 <destination>"
    echo ""
    echo "Export GPG master key as a tar.gz archive to a local or remote destination."
    echo ""
    echo "Examples:"
    echo "    $0 /mnt/usb                       # Export to USB stick"
    echo "    $0 user@server:/path/to/backup    # Export to remote server via SSH"
    echo ""
    echo "Creates:"
    echo "    ${ARCHIVE_NAME} - Archive containing:"
    echo "        - private.asc      - Private key (encrypted)"
    echo "        - public.asc       - Public key"
    echo "        - ownertrust.txt   - Trust settings"
}

# Check if destination is provided
if [[ $# -lt 1 ]]; then
    usage
    exit 1
fi

DEST="$1"

# Check if GPG key exists
if ! gpg --list-secret-keys "$GPG_KEY_ID" &> /dev/null; then
    echo "ERROR: GPG key not found: $GPG_KEY_ID"
    echo ""
    echo "Available secret keys:"
    gpg --list-secret-keys --keyid-format LONG 2>/dev/null || echo "    (none)"
    exit 1
fi

# Determine if destination is remote (contains :)
is_remote() {
    [[ "$1" == *":"* ]]
}

# Check if archive already exists
check_existing_archive() {
    local dest="$1"
    local exists=false
    
    if is_remote "$dest"; then
        local host="${dest%%:*}"
        local path="${dest#*:}"
        if ssh "$host" "test -f '$path/${ARCHIVE_NAME}'" 2>/dev/null; then
            exists=true
        fi
    else
        if test -f "$dest/${ARCHIVE_NAME}"; then
            exists=true
        fi
    fi
    
    if $exists; then
        echo "WARNING: Archive already exists at destination."
        read -p "Override existing archive? [y/N] " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "Aborted."
            exit 0
        fi
    fi
}

# Copy archive to destination
copy_to_dest() {
    local archive="$1"
    local dest="$2"
    
    if is_remote "$dest"; then
        scp "$archive" "$dest/"
    else
        mkdir -p "$dest"
        cp "$archive" "$dest/"
    fi
}

echo "==> Exporting GPG key: $GPG_KEY_ID"

# Check for existing archive
check_existing_archive "$DEST"

# Create temp directory
TMP_DIR=$(mktemp -d)
trap "rm -rf $TMP_DIR" EXIT

echo "==> Exporting private key..."
gpg --armor --export-secret-keys "$GPG_KEY_ID" > "$TMP_DIR/private.asc"

echo "==> Exporting public key..."
gpg --armor --export "$GPG_KEY_ID" > "$TMP_DIR/public.asc"

echo "==> Exporting ownertrust..."
gpg --export-ownertrust | grep "$GPG_KEY_ID" > "$TMP_DIR/ownertrust.txt" || true

echo "==> Creating archive..."
tar -czf "$TMP_DIR/${ARCHIVE_NAME}" -C "$TMP_DIR" private.asc public.asc ownertrust.txt

echo "==> Copying to destination: $DEST"
copy_to_dest "$TMP_DIR/${ARCHIVE_NAME}" "$DEST"

echo ""
echo "==> Export completed successfully!"
echo ""
echo "Archive exported to: $DEST/${ARCHIVE_NAME}"
echo ""
echo "To import on another machine, run:"
echo "    ./import-key.sh $DEST/${ARCHIVE_NAME}"

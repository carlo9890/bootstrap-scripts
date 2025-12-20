#!/bin/bash
set -euo pipefail

# Export GPG master key for backup
# Exports private key, public key, and ownertrust to USB or remote location

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/.env"

KEY_PREFIX="master-key"

usage() {
    echo "Usage: $0 <destination>"
    echo ""
    echo "Export GPG master key to a local or remote destination."
    echo ""
    echo "Examples:"
    echo "    $0 /mnt/usb                       # Export to USB stick"
    echo "    $0 user@server:/path/to/backup    # Export to remote server via SSH"
    echo ""
    echo "Files exported:"
    echo "    ${KEY_PREFIX}-private.asc      - Private key (encrypted)"
    echo "    ${KEY_PREFIX}-public.asc       - Public key"
    echo "    ${KEY_PREFIX}-ownertrust.txt   - Trust settings"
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

# Check if any export files already exist
check_existing_files() {
    local dest="$1"
    local files_exist=false
    
    if is_remote "$dest"; then
        # Single SSH connection to check all files
        local host="${dest%%:*}"
        local path="${dest#*:}"
        if ssh "$host" "test -f '$path/${KEY_PREFIX}-private.asc' || test -f '$path/${KEY_PREFIX}-public.asc' || test -f '$path/${KEY_PREFIX}-ownertrust.txt'" 2>/dev/null; then
            files_exist=true
        fi
    else
        for file in "${KEY_PREFIX}-private.asc" "${KEY_PREFIX}-public.asc" "${KEY_PREFIX}-ownertrust.txt"; do
            if test -f "$dest/$file"; then
                files_exist=true
                break
            fi
        done
    fi
    
    if $files_exist; then
        echo "WARNING: Export files already exist at destination."
        read -p "Override existing files? [y/N] " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "Aborted."
            exit 0
        fi
    fi
}

# Copy files to destination
copy_to_dest() {
    local src_dir="$1"
    local dest="$2"
    
    if is_remote "$dest"; then
        scp "$src_dir/${KEY_PREFIX}-private.asc" \
            "$src_dir/${KEY_PREFIX}-public.asc" \
            "$src_dir/${KEY_PREFIX}-ownertrust.txt" \
            "$dest/"
    else
        mkdir -p "$dest"
        cp "$src_dir/${KEY_PREFIX}-private.asc" \
           "$src_dir/${KEY_PREFIX}-public.asc" \
           "$src_dir/${KEY_PREFIX}-ownertrust.txt" \
           "$dest/"
    fi
}

echo "==> Exporting GPG key: $GPG_KEY_ID"

# Check for existing files
check_existing_files "$DEST"

# Create temp directory
TMP_DIR=$(mktemp -d)
trap "rm -rf $TMP_DIR" EXIT

echo "==> Exporting private key..."
gpg --armor --export-secret-keys "$GPG_KEY_ID" > "$TMP_DIR/${KEY_PREFIX}-private.asc"

echo "==> Exporting public key..."
gpg --armor --export "$GPG_KEY_ID" > "$TMP_DIR/${KEY_PREFIX}-public.asc"

echo "==> Exporting ownertrust..."
gpg --export-ownertrust | grep "$GPG_KEY_ID" > "$TMP_DIR/${KEY_PREFIX}-ownertrust.txt" || true

echo "==> Copying to destination: $DEST"
copy_to_dest "$TMP_DIR" "$DEST"

echo ""
echo "==> Export completed successfully!"
echo ""
echo "Files exported to $DEST:"
echo "    ${KEY_PREFIX}-private.asc      - Private key (encrypted with passphrase)"
echo "    ${KEY_PREFIX}-public.asc       - Public key"
echo "    ${KEY_PREFIX}-ownertrust.txt   - Trust settings"
echo ""
echo "To import on another machine, run:"
echo "    ./import-key.sh $DEST"

#!/bin/bash
set -euo pipefail

# Import GPG master key from backup
# Imports private key, public key, and ownertrust from a tar.gz archive

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/.env"

usage() {
    echo "Usage: $0 <archive>"
    echo ""
    echo "Import GPG master key from a tar.gz archive (local or remote)."
    echo ""
    echo "Examples:"
    echo "    $0 /mnt/usb/gpg-key-backup.tar.gz                       # Import from USB stick"
    echo "    $0 user@server:/path/to/gpg-key-backup.tar.gz           # Import from remote server via SSH"
    echo ""
    echo "Expected archive contents:"
    echo "    - private.asc      - Private key (encrypted)"
    echo "    - public.asc       - Public key"
    echo "    - ownertrust.txt   - Trust settings"
}

# Check if source is provided
if [[ $# -lt 1 ]]; then
    usage
    exit 1
fi

SRC="$1"

# Determine if source is remote (contains : but not Windows drive letter)
is_remote() {
    [[ "$1" == *":"* ]] && [[ ! "$1" =~ ^[A-Za-z]:/ ]]
}

# Copy archive from source
copy_archive() {
    local src="$1"
    local dest_dir="$2"
    
    if is_remote "$src"; then
        scp "$src" "$dest_dir/"
    else
        cp "$src" "$dest_dir/"
    fi
}

echo "==> Importing GPG key from: $SRC"

# Check if key is already imported
if gpg --list-secret-keys "$GPG_KEY_ID" &> /dev/null; then
    echo "==> GPG key already exists: $GPG_KEY_ID"
    echo "    Skipping import."
    exit 0
fi

# Create temp directory
TMP_DIR=$(mktemp -d)
trap "rm -rf $TMP_DIR" EXIT

echo "==> Copying archive..."
copy_archive "$SRC" "$TMP_DIR"

# Get the archive filename
ARCHIVE_NAME=$(basename "$SRC")

echo "==> Extracting archive..."
tar -xzf "$TMP_DIR/$ARCHIVE_NAME" -C "$TMP_DIR"

# Verify required files exist
if [[ ! -f "$TMP_DIR/private.asc" ]] || [[ ! -f "$TMP_DIR/public.asc" ]]; then
    echo "ERROR: Archive does not contain required files (private.asc, public.asc)"
    exit 1
fi

echo "==> Importing public key..."
gpg --import "$TMP_DIR/public.asc"

echo "==> Importing private key..."
echo "    (You may be prompted for the key passphrase)"
gpg --import "$TMP_DIR/private.asc"

# Import ownertrust if it exists
if [[ -f "$TMP_DIR/ownertrust.txt" ]]; then
    echo "==> Importing ownertrust..."
    gpg --import-ownertrust "$TMP_DIR/ownertrust.txt"
fi

echo ""
echo "==> Import completed successfully!"
echo ""
echo "Imported GPG key: $GPG_KEY_ID"
echo ""
echo "You can verify with:"
echo "    gpg --list-secret-keys $GPG_KEY_ID"

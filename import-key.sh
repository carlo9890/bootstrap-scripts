#!/bin/bash
set -euo pipefail

# Import GPG master key from backup
# Imports private key, public key, and ownertrust from USB or remote location

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/.env"

KEY_PREFIX="master-key"

usage() {
    echo "Usage: $0 <source>"
    echo ""
    echo "Import GPG master key from a local or remote source."
    echo ""
    echo "Examples:"
    echo "    $0 /mnt/usb                       # Import from USB stick"
    echo "    $0 user@server:/path/to/backup    # Import from remote server via SSH"
    echo ""
    echo "Expected files:"
    echo "    ${KEY_PREFIX}-private.asc      - Private key (encrypted)"
    echo "    ${KEY_PREFIX}-public.asc       - Public key"
    echo "    ${KEY_PREFIX}-ownertrust.txt   - Trust settings"
}

# Check if source is provided
if [[ $# -lt 1 ]]; then
    usage
    exit 1
fi

SRC="$1"

# Determine if source is remote (contains :)
is_remote() {
    [[ "$1" == *":"* ]]
}

# Check if file exists at source
file_exists() {
    local src="$1"
    local file="$2"
    
    if is_remote "$src"; then
        local host="${src%%:*}"
        local path="${src#*:}"
        ssh "$host" "test -f '$path/$file'" 2>/dev/null
    else
        test -f "$src/$file"
    fi
}

# Copy files from source
copy_from_src() {
    local src="$1"
    local dest_dir="$2"
    
    if is_remote "$src"; then
        scp "$src/${KEY_PREFIX}-private.asc" \
            "$src/${KEY_PREFIX}-public.asc" \
            "$src/${KEY_PREFIX}-ownertrust.txt" \
            "$dest_dir/"
    else
        cp "$src/${KEY_PREFIX}-private.asc" \
           "$src/${KEY_PREFIX}-public.asc" \
           "$src/${KEY_PREFIX}-ownertrust.txt" \
           "$dest_dir/"
    fi
}

echo "==> Importing GPG key from: $SRC"

# Check if required files exist
echo "==> Checking for key files..."
missing_files=false
for file in "${KEY_PREFIX}-private.asc" "${KEY_PREFIX}-public.asc"; do
    if ! file_exists "$SRC" "$file"; then
        echo "ERROR: Required file not found: $file"
        missing_files=true
    fi
done

if $missing_files; then
    echo ""
    echo "Please ensure the following files exist at $SRC:"
    echo "    ${KEY_PREFIX}-private.asc"
    echo "    ${KEY_PREFIX}-public.asc"
    echo "    ${KEY_PREFIX}-ownertrust.txt (optional)"
    exit 1
fi

# Check if key is already imported
if gpg --list-secret-keys "$GPG_KEY_ID" &> /dev/null; then
    echo "==> GPG key already exists: $GPG_KEY_ID"
    echo "    Skipping import."
    exit 0
fi

# Create temp directory
TMP_DIR=$(mktemp -d)
trap "rm -rf $TMP_DIR" EXIT

echo "==> Copying key files..."
copy_from_src "$SRC" "$TMP_DIR"

echo "==> Importing public key..."
gpg --import "$TMP_DIR/${KEY_PREFIX}-public.asc"

echo "==> Importing private key..."
echo "    (You may be prompted for the key passphrase)"
gpg --import "$TMP_DIR/${KEY_PREFIX}-private.asc"

# Import ownertrust if it exists
if [[ -f "$TMP_DIR/${KEY_PREFIX}-ownertrust.txt" ]]; then
    echo "==> Importing ownertrust..."
    gpg --import-ownertrust "$TMP_DIR/${KEY_PREFIX}-ownertrust.txt"
fi

echo ""
echo "==> Import completed successfully!"
echo ""
echo "Imported GPG key: $GPG_KEY_ID"
echo ""
echo "You can verify with:"
echo "    gpg --list-secret-keys $GPG_KEY_ID"

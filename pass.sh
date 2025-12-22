#!/bin/bash
set -euo pipefail

# Wrapper script for pass that uses the local password store
# Forwards all arguments to pass with the correct PASSWORD_STORE_DIR

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PASSWORD_STORE_DIR="$SCRIPT_DIR/pass-store"

# Forward all arguments to pass
exec pass "$@"

#!/bin/bash
set -euo pipefail

# Validate GitHub tokens stored in the local password store

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/.env"

export PASSWORD_STORE_DIR="$SCRIPT_DIR/pass-store"

echo "==> Validating GitHub tokens in password store"
echo ""

# List of GitHub users to validate
GITHUB_USERS=("$GITHUB_USER")

errors=0

for user in "${GITHUB_USERS[@]}"; do
    entry="github/$user"
    echo "Checking: $entry"
    
    # Check if entry exists
    if ! pass show "$entry" &> /dev/null; then
        echo "    ERROR: Entry not found"
        ((errors++))
        continue
    fi
    
    # Get token
    token=$(pass show "$entry")
    
    # Validate against GitHub API
    response=$(curl -s -H "Authorization: token $token" https://api.github.com/user)
    token_user=$(echo "$response" | sed -n 's/.*"login"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    
    if [[ -z "$token_user" ]]; then
        echo "    ERROR: Invalid or expired token"
        echo "    API response:"
        echo "$response" | sed 's/^/        /'
        ((errors++))
    elif [[ "$token_user" != "$user" ]]; then
        echo "    ERROR: Token belongs to '$token_user', expected '$user'"
        ((errors++))
    else
        echo "    OK: Token valid for user '$token_user'"
    fi
    echo ""
done

if [[ $errors -gt 0 ]]; then
    echo "==> Validation failed with $errors error(s)"
    echo ""
    echo "To update a token, use:"
    echo "    ./pass.sh insert -f github/<username>"
    exit 1
else
    echo "==> All tokens validated successfully"
fi

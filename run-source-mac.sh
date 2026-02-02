#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Running ccquick-rag from source (macOS) ==="

# Verify prerequisites
if ! command -v jq &>/dev/null; then
    echo "Error: jq is required. Install: brew install jq"
    exit 1
fi

# Check Bash version (macOS ships with 3.2, need 4+)
BASH_MAJOR="${BASH_VERSINFO[0]}"
if [ "$BASH_MAJOR" -lt 4 ]; then
    echo "Warning: Bash $BASH_VERSION detected. Bash 4+ recommended."
    echo "Install: brew install bash"
fi

if [ ! -d "$HOME/.claude" ]; then
    echo "Error: Claude Code not found at ~/.claude"
    echo "Install Claude Code first: https://docs.anthropic.com/en/docs/claude-code"
    exit 1
fi

# Run installer
./install.sh "$@"

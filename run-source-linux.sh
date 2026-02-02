#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Running ccquick-rag from source (Linux) ==="

# Verify prerequisites
if ! command -v jq &>/dev/null; then
    echo "Error: jq is required. Install: sudo apt install jq"
    exit 1
fi

if [ ! -d "$HOME/.claude" ]; then
    echo "Error: Claude Code not found at ~/.claude"
    echo "Install Claude Code first: https://docs.anthropic.com/en/docs/claude-code"
    exit 1
fi

# Run installer
./install.sh "$@"

#!/bin/bash
# ══════════════════════════════════════════════════════════════
# ccquick-rag Installer
# Zero-infrastructure RAG for Claude Code
#
# Usage: ./install.sh [--no-backfill] [--no-haiku]
# ══════════════════════════════════════════════════════════════

set -u

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

NO_BACKFILL=false
NO_HAIKU=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --no-backfill) NO_BACKFILL=true; shift ;;
        --no-haiku)    NO_HAIKU=true; shift ;;
        --help|-h)
            echo "ccquick-rag Installer"
            echo ""
            echo "Usage: ./install.sh [options]"
            echo ""
            echo "Options:"
            echo "  --no-backfill  Skip historical session export"
            echo "  --no-haiku     Use local topic extraction instead of AI labeling"
            echo "  --help         Show this help"
            exit 0
            ;;
        *) shift ;;
    esac
done

echo -e "${BOLD}${CYAN}"
echo "  ╔═══════════════════════════════════════╗"
echo "  ║         ccquick-rag installer         ║"
echo "  ║   Zero-Infrastructure RAG for Claude  ║"
echo "  ╚═══════════════════════════════════════╝"
echo -e "${RESET}"

# ── Step 1: Verify Claude Code installation ──
echo -e "${BOLD}[1/6] Checking prerequisites...${RESET}"

if [ ! -d "$CLAUDE_DIR" ]; then
    echo -e "${RED}Error: Claude Code directory not found at ${CLAUDE_DIR}${RESET}"
    echo "Install Claude Code first: https://docs.anthropic.com/en/docs/claude-code"
    exit 1
fi

if ! command -v jq &>/dev/null; then
    echo -e "${RED}Error: jq is required but not installed${RESET}"
    echo "Install: sudo apt install jq (Debian/Ubuntu) or brew install jq (macOS)"
    exit 1
fi

if ! command -v claude &>/dev/null; then
    echo -e "${YELLOW}Warning: claude CLI not found in PATH${RESET}"
    echo -e "${DIM}AI topic labeling will use local fallback${RESET}"
fi

echo -e "${GREEN}  Claude Code found at ${CLAUDE_DIR}${RESET}"

# ── Step 2: Create directories ──
echo -e "${BOLD}[2/6] Creating directories...${RESET}"
mkdir -p "$CLAUDE_DIR/hooks"
mkdir -p "$CLAUDE_DIR/knowledge"
echo -e "${GREEN}  Created hooks/ and knowledge/${RESET}"

# ── Step 3: Install scripts ──
echo -e "${BOLD}[3/6] Installing scripts...${RESET}"

cp "$SCRIPT_DIR/src/pre-compact-export.sh" "$CLAUDE_DIR/hooks/pre-compact-export.sh"
chmod +x "$CLAUDE_DIR/hooks/pre-compact-export.sh"
echo -e "${GREEN}  Installed pre-compact-export.sh → hooks/${RESET}"

cp "$SCRIPT_DIR/src/search.sh" "$CLAUDE_DIR/knowledge/search.sh"
chmod +x "$CLAUDE_DIR/knowledge/search.sh"
echo -e "${GREEN}  Installed search.sh → knowledge/${RESET}"

cp "$SCRIPT_DIR/src/rebuild-index.sh" "$CLAUDE_DIR/knowledge/rebuild-index.sh"
chmod +x "$CLAUDE_DIR/knowledge/rebuild-index.sh"
echo -e "${GREEN}  Installed rebuild-index.sh → knowledge/${RESET}"

cp "$SCRIPT_DIR/src/backfill.sh" "$CLAUDE_DIR/knowledge/backfill.sh"
chmod +x "$CLAUDE_DIR/knowledge/backfill.sh"
echo -e "${GREEN}  Installed backfill.sh → knowledge/${RESET}"

# ── Step 4: Create symlinks for PATH access ──
echo -e "${BOLD}[4/6] Creating command aliases...${RESET}"

BIN_DIR="$HOME/.local/bin"
mkdir -p "$BIN_DIR"

ln -sf "$CLAUDE_DIR/knowledge/search.sh" "$BIN_DIR/ccrag-search"
ln -sf "$CLAUDE_DIR/knowledge/rebuild-index.sh" "$BIN_DIR/ccrag-rebuild"
ln -sf "$CLAUDE_DIR/knowledge/backfill.sh" "$BIN_DIR/ccrag-backfill"

echo -e "${GREEN}  Created: ccrag-search, ccrag-rebuild, ccrag-backfill${RESET}"

# Check if ~/.local/bin is in PATH
if ! echo "$PATH" | grep -q "$BIN_DIR"; then
    echo -e "${YELLOW}  Note: Add ~/.local/bin to your PATH if not already there:${RESET}"
    echo -e "${DIM}  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc${RESET}"
fi

# ── Step 5: Wire PreCompact hook into settings.json ──
echo -e "${BOLD}[5/6] Configuring PreCompact hook...${RESET}"

SETTINGS_FILE="$CLAUDE_DIR/settings.json"

if [ ! -f "$SETTINGS_FILE" ]; then
    # No settings file — create one
    cat > "$SETTINGS_FILE" << EOF
{
  "hooks": {
    "PreCompact": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "${CLAUDE_DIR}/hooks/pre-compact-export.sh"
          }
        ]
      }
    ]
  }
}
EOF
    echo -e "${GREEN}  Created settings.json with PreCompact hook${RESET}"
else
    # Settings file exists — check if hook already configured
    if grep -q "pre-compact-export" "$SETTINGS_FILE" 2>/dev/null; then
        echo -e "${GREEN}  PreCompact hook already configured${RESET}"
    else
        # Merge hook into existing settings using jq
        HOOK_JSON=$(jq -n --arg cmd "${CLAUDE_DIR}/hooks/pre-compact-export.sh" \
            '{"hooks":{"PreCompact":[{"matcher":"","hooks":[{"type":"command","command":$cmd}]}]}}')

        if command -v jq &>/dev/null; then
            cp "$SETTINGS_FILE" "${SETTINGS_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
            MERGED=$(jq -s '
                .[0] as $existing |
                .[1] as $new |
                $existing | .hooks.PreCompact = (($existing.hooks.PreCompact // []) + $new.hooks.PreCompact)
            ' "$SETTINGS_FILE" <(echo "$HOOK_JSON"))
            echo "$MERGED" > "$SETTINGS_FILE"
            echo -e "${GREEN}  Merged PreCompact hook into existing settings.json${RESET}"
        else
            echo -e "${YELLOW}  Warning: Could not merge settings (jq required)${RESET}"
            echo -e "${DIM}  Add the PreCompact hook manually — see README.md${RESET}"
        fi
    fi
fi

# ── Step 6: Optional backfill ──
echo -e "${BOLD}[6/6] Historical backfill...${RESET}"

TRANSCRIPT_COUNT=$(find "$CLAUDE_DIR/projects/" -maxdepth 2 -name "*.jsonl" -type f 2>/dev/null | wc -l | tr -d ' ')

if $NO_BACKFILL; then
    echo -e "${DIM}  Skipped (--no-backfill). Run later with: ccrag-backfill${RESET}"
elif [ "$TRANSCRIPT_COUNT" -eq 0 ]; then
    echo -e "${DIM}  No existing sessions found — nothing to backfill${RESET}"
else
    echo -e "  Found ${BOLD}${TRANSCRIPT_COUNT}${RESET} existing sessions."
    echo -e "  Starting backfill in background..."

    BACKFILL_ARGS=""
    $NO_HAIKU && BACKFILL_ARGS="--no-haiku"

    nohup "$CLAUDE_DIR/knowledge/backfill.sh" $BACKFILL_ARGS > /tmp/ccrag-backfill.log 2>&1 &
    BACKFILL_PID=$!

    echo -e "${GREEN}  Backfill running (PID: ${BACKFILL_PID})${RESET}"
    echo -e "${DIM}  Monitor: tail -f /tmp/ccrag-backfill.log${RESET}"
fi

# ── Done ──
echo ""
echo -e "${BOLD}${GREEN}══════════════════════════════════════════${RESET}"
echo -e "${BOLD}${GREEN}  ccquick-rag installed successfully!${RESET}"
echo -e "${BOLD}${GREEN}══════════════════════════════════════════${RESET}"
echo ""
echo -e "Commands available:"
echo -e "  ${CYAN}ccrag-search${RESET} <query>      Search all session history"
echo -e "  ${CYAN}ccrag-rebuild${RESET}             Rebuild global indexes"
echo -e "  ${CYAN}ccrag-backfill${RESET}            Export historical sessions"
echo ""
echo -e "Session exports are automatic — every compaction triggers an export."
echo -e "Claude Code will search past sessions when stuck or asked."
echo ""
echo -e "${DIM}Add to CLAUDE.md for best results — see README.md${RESET}"

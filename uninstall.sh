#!/bin/bash
# ══════════════════════════════════════════════════════════════
# ccquick-rag Uninstaller
# Cleanly removes ccquick-rag without breaking Claude Code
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

echo -e "${BOLD}${CYAN}ccquick-rag Uninstaller${RESET}"
echo ""

# ── Remove scripts ──
echo -e "${BOLD}[1/4] Removing scripts...${RESET}"
rm -f "$CLAUDE_DIR/hooks/pre-compact-export.sh"
rm -f "$CLAUDE_DIR/knowledge/search.sh"
rm -f "$CLAUDE_DIR/knowledge/rebuild-index.sh"
rm -f "$CLAUDE_DIR/knowledge/backfill.sh"
echo -e "${GREEN}  Scripts removed${RESET}"

# ── Remove symlinks ──
echo -e "${BOLD}[2/4] Removing command aliases...${RESET}"
rm -f "$HOME/.local/bin/ccrag-search"
rm -f "$HOME/.local/bin/ccrag-rebuild"
rm -f "$HOME/.local/bin/ccrag-backfill"
echo -e "${GREEN}  Aliases removed${RESET}"

# ── Remove hook from settings.json ──
echo -e "${BOLD}[3/4] Removing PreCompact hook from settings...${RESET}"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"

if [ -f "$SETTINGS_FILE" ] && command -v jq &>/dev/null; then
    # Remove the PreCompact hook, preserve everything else
    # Backup before modifying
    cp "$SETTINGS_FILE" "${SETTINGS_FILE}.backup.$(date +%Y%m%d_%H%M%S)"
    # Remove only ccquick-rag hook entries, preserve other PreCompact hooks
    CLEANED=$(jq '
        if .hooks.PreCompact then
            .hooks.PreCompact |= map(
                select(.hooks | all(.command | contains("pre-compact-export") | not))
            ) |
            if (.hooks.PreCompact | length) == 0 then del(.hooks.PreCompact) else . end
        else . end |
        if .hooks == {} then del(.hooks) else . end
    ' "$SETTINGS_FILE" 2>/dev/null)
    if [ -n "$CLEANED" ]; then
        echo "$CLEANED" > "$SETTINGS_FILE"
        echo -e "${GREEN}  PreCompact hook removed from settings.json${RESET}"
    fi
else
    echo -e "${YELLOW}  Manual removal needed — edit ${SETTINGS_FILE}${RESET}"
fi

# ── Keep or remove data ──
echo -e "${BOLD}[4/4] Session export data...${RESET}"

EXPORT_COUNT=$(find "$CLAUDE_DIR/projects/" -path "*/session-exports/*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
echo -e "${YELLOW}  ${EXPORT_COUNT} session exports exist across your projects.${RESET}"
echo -e "${DIM}  These are kept by default (they're your data, not ours).${RESET}"
echo -e "${DIM}  To remove: find ~/.claude/projects/ -name 'session-exports' -type d -exec rm -rf {} +${RESET}"

# ── Remove generated indexes ──
rm -f "$CLAUDE_DIR/knowledge/master-index.md"
rm -f "$CLAUDE_DIR/knowledge/by-topic.md"
echo -e "${GREEN}  Global indexes removed${RESET}"

echo ""
echo -e "${GREEN}${BOLD}ccquick-rag uninstalled.${RESET}"
echo -e "${DIM}Session exports preserved. Claude Code settings intact.${RESET}"

#!/bin/bash
# ══════════════════════════════════════════════════════════════
# ccquick-rag: Historical Session Backfill
# Exports all existing session transcripts to populate the
# knowledge base with historical data.
#
# Usage: ccrag-backfill [--no-haiku] [--dry-run]
#
# Part of ccquick-rag — zero-infrastructure RAG for Claude Code
# https://github.com/sanchez314c/claude-quick-rag
# ══════════════════════════════════════════════════════════════

set -u

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
PROJECTS_DIR="${CLAUDE_DIR}/projects"
EXPORT_HOOK="${CLAUDE_DIR}/hooks/pre-compact-export.sh"
KNOWLEDGE_DIR="${CLAUDE_DIR}/knowledge"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# ── Parse args ──
DRY_RUN=false
export CCRAG_USE_HAIKU="${CCRAG_USE_HAIKU:-true}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --no-haiku)  export CCRAG_USE_HAIKU="false"; shift ;;
        --dry-run)   DRY_RUN=true; shift ;;
        --help|-h)
            echo "ccquick-rag Historical Backfill"
            echo ""
            echo "Usage: ccrag-backfill [options]"
            echo ""
            echo "Options:"
            echo "  --no-haiku  Skip AI topic labeling (faster, uses local extraction)"
            echo "  --dry-run   Show what would be exported without doing it"
            echo "  --help      Show this help"
            exit 0
            ;;
        *)  shift ;;
    esac
done

echo -e "${BOLD}${CYAN}══════════════════════════════════════════${RESET}"
echo -e "${BOLD}${CYAN}  ccquick-rag: Knowledge Base Backfill${RESET}"
echo -e "${BOLD}${CYAN}══════════════════════════════════════════${RESET}"
echo ""

if [ ! -x "$EXPORT_HOOK" ]; then
    echo -e "${RED}Error: Export hook not found at ${EXPORT_HOOK}${RESET}"
    echo "Run the installer first: ./install.sh"
    exit 1
fi

# Find all session transcripts
TRANSCRIPTS=$(find "$PROJECTS_DIR" -maxdepth 2 -name "*.jsonl" -type f 2>/dev/null | sort)
TOTAL=$(echo "$TRANSCRIPTS" | grep -c '.' || echo "0")

echo -e "Found ${BOLD}${TOTAL}${RESET} session transcripts."
[ "$CCRAG_USE_HAIKU" = "false" ] && echo -e "${DIM}Haiku labeling disabled — using local extraction${RESET}"
$DRY_RUN && echo -e "${YELLOW}DRY RUN — no files will be created${RESET}"
echo ""

EXPORTED=0
SKIPPED=0
FAILED=0

while IFS= read -r transcript; do
    [ -z "$transcript" ] && continue

    SESSION_ID=$(basename "$transcript" .jsonl)
    PROJECT_DIR=$(dirname "$transcript")
    EXPORT_DIR="${PROJECT_DIR}/session-exports"

    # Skip if already exported
    if [ -d "$EXPORT_DIR" ] && ls "$EXPORT_DIR"/*.md &>/dev/null && grep -rlF -- "$SESSION_ID" "$EXPORT_DIR"/*.md &>/dev/null; then
        SKIPPED=$((SKIPPED + 1))
        echo -e "  ${YELLOW}SKIP${RESET} ${SESSION_ID:0:8} (already exported)"
        continue
    fi

    # Check for meaningful content
    USER_MSGS=$(jq -r 'select(.type == "user")' "$transcript" 2>/dev/null | head -1)
    if [ -z "$USER_MSGS" ]; then
        SKIPPED=$((SKIPPED + 1))
        echo -e "  ${YELLOW}SKIP${RESET} ${SESSION_ID:0:8} (empty)"
        continue
    fi

    if $DRY_RUN; then
        echo -e "  ${CYAN}WOULD EXPORT${RESET} ${SESSION_ID:0:8}"
        EXPORTED=$((EXPORTED + 1))
        continue
    fi

    PROJECT_SLUG=$(basename "$PROJECT_DIR")
    CWD=$(echo "$PROJECT_SLUG" | sed 's/^-/\//' | sed 's/-/\//g')

    if jq -n \
        --arg sid "$SESSION_ID" \
        --arg cwd "$CWD" \
        --arg tp "$transcript" \
        '{session_id: $sid, trigger: "backfill", cwd: $cwd, hook_event_name: "PreCompact", transcript_path: $tp, custom_instructions: ""}' \
        | "$EXPORT_HOOK" 2>/dev/null; then
        EXPORTED=$((EXPORTED + 1))
        echo -e "  ${GREEN}EXPORTED${RESET} ${SESSION_ID:0:8}"
    else
        FAILED=$((FAILED + 1))
        echo -e "  ${RED}FAILED${RESET} ${SESSION_ID:0:8}"
    fi

    # Delay between exports (skip if no haiku)
    [ "$CCRAG_USE_HAIKU" = "true" ] && sleep 1

done <<< "$TRANSCRIPTS"

echo ""
echo -e "${BOLD}${CYAN}══════════════════════════════════════════${RESET}"
echo -e "  ${GREEN}Exported: ${EXPORTED}${RESET}"
echo -e "  ${YELLOW}Skipped:  ${SKIPPED}${RESET}"
echo -e "  ${RED}Failed:   ${FAILED}${RESET}"
echo -e "${BOLD}${CYAN}══════════════════════════════════════════${RESET}"

# Rebuild global index
if ! $DRY_RUN; then
    echo ""
    echo -e "Rebuilding global index..."
    "${KNOWLEDGE_DIR}/rebuild-index.sh" 2>/dev/null || true
    echo -e "${GREEN}${BOLD}Backfill complete.${RESET}"
fi

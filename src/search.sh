#!/bin/bash
# ══════════════════════════════════════════════════════════════
# ccquick-rag: Knowledge Base Search
# Universal search across all session exports, memory files,
# and indexes. The retrieval layer of the RAG system.
#
# Usage:
#   ccrag-search <query>                    # Search everything
#   ccrag-search <query> --sessions         # Session exports only
#   ccrag-search <query> --memory           # Memory files only
#   ccrag-search <query> --project <name>   # Filter to project
#   ccrag-search <query> --context 5        # Lines of context
#   ccrag-search <query> --files-only       # Just list matching files
#
# Part of ccquick-rag — zero-infrastructure RAG for Claude Code
# https://github.com/sanchez314c/claude-quick-rag
# ══════════════════════════════════════════════════════════════

set -u

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
PROJECTS_DIR="${CLAUDE_DIR}/projects"
MEMORY_DIR="${CLAUDE_DIR}/memory"
KNOWLEDGE_DIR="${CLAUDE_DIR}/knowledge"

# ── Colors ──
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
DIM='\033[2m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Parse args ──
QUERY=""
SCOPE="all"
PROJECT_FILTER=""
CONTEXT_LINES=3
FILES_ONLY=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --sessions)    SCOPE="sessions"; shift ;;
        --memory)      SCOPE="memory"; shift ;;
        --project)     PROJECT_FILTER="$2"; shift 2 ;;
        --context)
            CONTEXT_LINES="$2"
            if ! [[ "$CONTEXT_LINES" =~ ^[0-9]+$ ]]; then
                echo "Error: --context requires a non-negative integer" >&2
                exit 1
            fi
            shift 2
            ;;
        --files-only)  FILES_ONLY=true; shift ;;
        --help|-h)
            echo "ccquick-rag Knowledge Search"
            echo ""
            echo "Usage: ccrag-search <query> [options]"
            echo ""
            echo "Options:"
            echo "  --sessions       Search session exports only"
            echo "  --memory         Search memory files only"
            echo "  --project <name> Filter to projects matching <name>"
            echo "  --context N      Show N lines of context (default: 3)"
            echo "  --files-only     Only list matching files"
            echo "  --help           Show this help"
            exit 0
            ;;
        *)
            if [ -z "$QUERY" ]; then
                QUERY="$1"
            else
                QUERY="$QUERY $1"
            fi
            shift
            ;;
    esac
done

if [ -z "$QUERY" ]; then
    echo -e "${RED}Error: No search query provided${RESET}"
    echo "Usage: ccrag-search <query> [--sessions|--memory] [--project <name>] [--context N] [--files-only]"
    exit 1
fi

# ── Build search paths ──
SEARCH_PATHS=()

if [ "$SCOPE" = "all" ] || [ "$SCOPE" = "sessions" ]; then
    if [ -n "$PROJECT_FILTER" ]; then
        for dir in "$PROJECTS_DIR"/*"$PROJECT_FILTER"*/session-exports; do
            [ -d "$dir" ] && SEARCH_PATHS+=("$dir")
        done
    else
        for dir in "$PROJECTS_DIR"/*/session-exports; do
            [ -d "$dir" ] && SEARCH_PATHS+=("$dir")
        done
    fi
fi

if [ "$SCOPE" = "all" ] || [ "$SCOPE" = "memory" ]; then
    [ -d "$MEMORY_DIR" ] && SEARCH_PATHS+=("$MEMORY_DIR")
    [ -d "$KNOWLEDGE_DIR" ] && SEARCH_PATHS+=("$KNOWLEDGE_DIR")
    for dir in "$PROJECTS_DIR"/*/memory; do
        [ -d "$dir" ] && SEARCH_PATHS+=("$dir")
    done
fi

if [ ${#SEARCH_PATHS[@]} -eq 0 ]; then
    echo -e "${YELLOW}No searchable knowledge base found. Run the backfill first.${RESET}"
    exit 0
fi

# ── Search ──
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║  ccquick-rag search: ${YELLOW}${QUERY}${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════╝${RESET}"
echo ""

TOTAL_MATCHES=0

for search_path in "${SEARCH_PATHS[@]}"; do
    RESULTS=$(grep -lFi -- "$QUERY" "$search_path"/*.md 2>/dev/null || true)

    if [ -n "$RESULTS" ]; then
        DISPLAY_PATH=$(echo "$search_path" | sed "s|$CLAUDE_DIR/||")

        echo -e "${MAGENTA}${BOLD}── ${DISPLAY_PATH} ──${RESET}"
        echo ""

        while IFS= read -r file; do
            FILENAME=$(basename "$file")
            MATCH_COUNT=$(grep -cFi -- "$QUERY" "$file" 2>/dev/null || echo "0")
            TOTAL_MATCHES=$((TOTAL_MATCHES + MATCH_COUNT))

            if $FILES_ONLY; then
                echo -e "  ${GREEN}${FILENAME}${RESET} ${DIM}(${MATCH_COUNT} matches)${RESET}"
            else
                echo -e "  ${GREEN}${BOLD}${FILENAME}${RESET} ${DIM}(${MATCH_COUNT} matches)${RESET}"
                grep -nFi -C "$CONTEXT_LINES" -- "$QUERY" "$file" 2>/dev/null \
                    | head -30 \
                    | sed "s/^/    /"
                echo ""
            fi
        done <<< "$RESULTS"
    fi
done

echo -e "${CYAN}${BOLD}Total: ${TOTAL_MATCHES} matches across knowledge base${RESET}"
echo -e "${DIM}Scope: ${SCOPE} | Context: ${CONTEXT_LINES} lines | Project: ${PROJECT_FILTER:-all}${RESET}"

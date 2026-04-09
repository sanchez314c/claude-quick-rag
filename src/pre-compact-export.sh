#!/bin/bash
# ══════════════════════════════════════════════════════════════
# ccquick-rag: PreCompact Session Export Hook
# Automatically exports readable markdown transcripts before
# Claude Code compaction events. The core capture engine.
#
# Part of ccquick-rag — zero-infrastructure RAG for Claude Code
# https://github.com/sanchez314c/claude-quick-rag
# ══════════════════════════════════════════════════════════════

set -u

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
KNOWLEDGE_DIR="${CLAUDE_DIR}/knowledge"

# ── Read hook input from stdin ──
HOOK_INPUT=$(cat)

SESSION_ID=$(echo "$HOOK_INPUT" | jq -r '.session_id // empty')
TRIGGER=$(echo "$HOOK_INPUT" | jq -r '.trigger // "unknown"')
CWD=$(echo "$HOOK_INPUT" | jq -r '.cwd // empty')
TRANSCRIPT_PATH=$(echo "$HOOK_INPUT" | jq -r '.transcript_path // empty')

# Bail if no session ID
if [ -z "$SESSION_ID" ]; then
    exit 0
fi

# Validate SESSION_ID format (hex/UUID characters only)
if [[ ! "$SESSION_ID" =~ ^[a-f0-9A-F-]{8,64}$ ]]; then
    exit 0
fi

# ── Locate transcript ──
if [ -n "$TRANSCRIPT_PATH" ] && [ -f "$TRANSCRIPT_PATH" ]; then
    TRANSCRIPT="$TRANSCRIPT_PATH"
else
    TRANSCRIPT=$(find "$CLAUDE_DIR/projects/" -name "${SESSION_ID}.jsonl" -type f 2>/dev/null | head -1)
fi

if [ -z "$TRANSCRIPT" ] || [ ! -f "$TRANSCRIPT" ]; then
    exit 0
fi

# ── Derive project directory and export path ──
PROJECT_DIR=$(dirname "$TRANSCRIPT")
EXPORT_DIR="${PROJECT_DIR}/session-exports"
mkdir -p "$EXPORT_DIR"

TIMESTAMP=$(date +"%Y-%m-%d_%H-%M")

# ── Extract first user messages for topic generation ──
USER_MSGS=$(jq -r '
    select(.type == "user") |
    .message.content[] |
    select(.type == "text") |
    .text
' "$TRANSCRIPT" 2>/dev/null | head -20 | cut -c1-500)

# ── Generate topic label ──
# Strategy: Try Claude haiku for smart labeling (fast + cheap)
# Falls back to local keyword extraction if unavailable
TOPIC=""
CCRAG_USE_HAIKU="${CCRAG_USE_HAIKU:-true}"

if [ "$CCRAG_USE_HAIKU" = "true" ] && command -v claude &>/dev/null; then
    TOPIC=$(printf 'Generate a 3-5 word kebab-case topic label summarizing this conversation. Reply with ONLY the label, nothing else.\n\nUser messages:\n%s' "$USER_MSGS" \
        | timeout 10 claude -p --model haiku --output-format text 2>/dev/null \
    | tr -d '\n' | tr ' ' '-' | tr '[:upper:]' '[:lower:]' \
    | sed 's/[^a-z0-9-]//g' | sed 's/--*/-/g' | sed 's/^-//' | sed 's/-$//' \
    | cut -c1-50)
fi

# ── Local fallback: strip stop words, take key terms ──
if [ -z "$TOPIC" ] || [ ${#TOPIC} -lt 5 ]; then
    FIRST_MSG=$(echo "$USER_MSGS" | head -1)
    TOPIC=$(echo "$FIRST_MSG" \
        | sed 's/[^a-zA-Z0-9 ]//g' \
        | tr '[:upper:]' '[:lower:]' \
        | sed 's/\b\(i\|am\|a\|the\|is\|it\|in\|on\|to\|for\|of\|with\|my\|me\|do\|not\|and\|or\|but\|have\|having\|was\|were\|be\|been\|are\|that\|this\|an\|its\|so\|how\|can\|we\|you\)\b//g' \
        | tr -s ' ' | sed 's/^ //' \
        | awk '{for(i=1;i<=NF && i<=5;i++) printf "%s-", $i}' \
        | sed 's/-$//' \
        | cut -c1-50)
fi

# Final fallback
if [ -z "$TOPIC" ] || [ ${#TOPIC} -lt 3 ]; then
    TOPIC="session-${SESSION_ID:0:8}"
fi

EXPORT_FILE="${EXPORT_DIR}/${TIMESTAMP}_${TOPIC}.md"

# ── Count messages for stats ──
USER_COUNT=$(jq -r 'select(.type == "user") | .type' "$TRANSCRIPT" 2>/dev/null | wc -l | tr -d ' ')
ASSISTANT_COUNT=$(jq -r 'select(.type == "assistant") | .type' "$TRANSCRIPT" 2>/dev/null | wc -l | tr -d ' ')
TOOL_COUNT=$(jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use") | .name' "$TRANSCRIPT" 2>/dev/null | wc -l | tr -d ' ')

# ── Derive human-readable project name from CWD ──
if [ -n "$CWD" ]; then
    PROJECT_DISPLAY="$CWD"
else
    PROJECT_DISPLAY=$(basename "$PROJECT_DIR" | sed 's/^-/\//' | sed 's/-/\//g')
fi

# ── Generate the markdown export ──
{
    echo "# Session: ${TOPIC}"
    echo ""
    echo "| Field | Value |"
    echo "|-------|-------|"
    echo "| **Date** | $(date '+%Y-%m-%d %H:%M:%S') |"
    echo "| **Session ID** | \`${SESSION_ID}\` |"
    echo "| **Project** | \`${PROJECT_DISPLAY}\` |"
    echo "| **Trigger** | ${TRIGGER} compaction |"
    echo "| **Messages** | ${USER_COUNT} user / ${ASSISTANT_COUNT} assistant |"
    echo "| **Tool Calls** | ${TOOL_COUNT} |"
    echo ""
    echo "---"
    echo ""

    # ── Process messages in order ──
    jq -r '
        if .type == "user" then
            .message.content[] |
            if .type == "text" then
                "## User\n\n" + .text + "\n\n---\n"
            elif .type == "image" then
                "## User\n\n*[Image attached]*\n\n---\n"
            else
                empty
            end
        elif .type == "assistant" then
            .message.content[] |
            if .type == "text" then
                "## Assistant\n\n" + .text + "\n\n---\n"
            elif .type == "tool_use" then
                "> **" + .name + "**"
                + (if .input.command then " — `" + (.input.command | split("\n") | .[0] | .[0:80]) + "`" else "" end)
                + (if .input.file_path then " — `" + .input.file_path + "`" else "" end)
                + (if .input.pattern then " — pattern: `" + .input.pattern + "`" else "" end)
                + "\n"
            else
                empty
            end
        else
            empty
        end
    ' "$TRANSCRIPT" 2>/dev/null

} > "$EXPORT_FILE"

# ── Update INDEX.md ──
INDEX_FILE="${EXPORT_DIR}/INDEX.md"

if [ ! -f "$INDEX_FILE" ]; then
    cat > "$INDEX_FILE" << 'HEADER'
# Session Export Index

Automatically generated by ccquick-rag before each compaction. Newest sessions at top.

| Date | Topic | Trigger | Messages | Tools | Session |
|------|-------|---------|----------|-------|---------|
HEADER
fi

ENTRY="| ${TIMESTAMP} | [${TOPIC}](${TIMESTAMP}_${TOPIC}.md) | ${TRIGGER} | ${USER_COUNT}u/${ASSISTANT_COUNT}a | ${TOOL_COUNT} | \`${SESSION_ID:0:8}\` |"

(
    flock -x 200 2>/dev/null || true
    INDEX_HEADER_LINES=6
    TMP=$(mktemp "${INDEX_FILE}.XXXXXX")
    {
        head -"$INDEX_HEADER_LINES" "$INDEX_FILE"
        echo "$ENTRY"
        tail -n +"$((INDEX_HEADER_LINES + 1))" "$INDEX_FILE"
    } > "$TMP" && mv "$TMP" "$INDEX_FILE" || rm -f "$TMP"
) 200>"${INDEX_FILE}.lock"

# ── Rebuild global knowledge index ──
REBUILD_SCRIPT="${KNOWLEDGE_DIR}/rebuild-index.sh"
if [ -x "$REBUILD_SCRIPT" ]; then
    "$REBUILD_SCRIPT" 2>/dev/null || true
fi

exit 0

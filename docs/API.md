# API Reference

## CLI Commands

### `ccrag-search <query> [options]`

Search across all session exports, memory files, and knowledge indexes.

| Option | Description | Default |
|--------|-------------|---------|
| `--sessions` | Search session exports only | Search everything |
| `--memory` | Search memory files only | Search everything |
| `--project <name>` | Filter to projects matching `<name>` | All projects |
| `--context N` | Show N lines of context around matches | 3 |
| `--files-only` | Only list matching files (no content) | Show content |
| `--help` | Show help | — |

**Examples:**
```bash
ccrag-search "authentication error"
ccrag-search "websocket" --sessions
ccrag-search "migration" --project my-app --context 10
ccrag-search "docker" --files-only
```

### `ccrag-rebuild`

Rebuild global knowledge indexes from all per-project session indexes. Generates:
- `~/.claude/knowledge/master-index.md` — all sessions grouped by project
- `~/.claude/knowledge/by-topic.md` — cross-project topic index with keyword frequency

No options. Runs silently and prints completion time.

### `ccrag-backfill [options]`

Export all existing JSONL session transcripts into the knowledge base.

| Option | Description | Default |
|--------|-------------|---------|
| `--no-haiku` | Skip AI topic labeling, use local keyword extraction | Use Haiku |
| `--dry-run` | Show what would be exported without creating files | Export for real |
| `--help` | Show help | — |

**Examples:**
```bash
ccrag-backfill                 # Full backfill with Haiku labeling
ccrag-backfill --no-haiku      # Faster, local-only labels
ccrag-backfill --dry-run       # Preview without exporting
```

## Hook Interface

### PreCompact Hook

**Script:** `~/.claude/hooks/pre-compact-export.sh`

**Trigger:** Claude Code fires this hook before compacting conversation context (~80% full).

**Input:** JSON on stdin:

```json
{
  "session_id": "abc123-def456-...",
  "trigger": "auto",
  "cwd": "/home/user/projects/my-app",
  "hook_event_name": "PreCompact",
  "transcript_path": "/home/user/.claude/projects/-slug/abc123.jsonl",
  "custom_instructions": ""
}
```

| Field | Type | Description |
|-------|------|-------------|
| `session_id` | string | Unique session identifier |
| `trigger` | string | What caused compaction (`auto`, `manual`, `backfill`) |
| `cwd` | string | Working directory of the session |
| `hook_event_name` | string | Always `PreCompact` |
| `transcript_path` | string | Path to the JSONL transcript file |
| `custom_instructions` | string | Custom instructions (unused by ccquick-rag) |

**Output:** Markdown file at `~/.claude/projects/{slug}/session-exports/{timestamp}_{topic}.md`

**Exit code:** Always 0 (non-zero would block compaction).

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `CLAUDE_DIR` | Override Claude Code directory path | `~/.claude` |
| `CCRAG_USE_HAIKU` | Enable/disable Haiku topic labeling | `true` |

## Export File Format

Each session export is a self-contained Markdown file:

```markdown
# Session: {topic-label}

| Field | Value |
|-------|-------|
| **Date** | 2025-02-08 14:30:22 |
| **Session ID** | `a1b2c3d4` |
| **Project** | `/home/user/projects/my-app` |
| **Trigger** | auto compaction |
| **Messages** | 12 user / 14 assistant |
| **Tool Calls** | 47 |

---

## User

[message content]

---

## Assistant

[response content]

> **ToolName** — `command or file path`

---
```

## Index File Format

### Per-Project INDEX.md

```markdown
| Date | Topic | Trigger | Messages | Tools | Session |
|------|-------|---------|----------|-------|---------|
| 2025-02-08_14-30 | [fix-auth-bug](2025-02-08_14-30_fix-auth-bug.md) | auto | 12u/14a | 47 | `a1b2c3d4` |
```

Newest entries at top. Updated automatically by `pre-compact-export.sh`.

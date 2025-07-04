# How ccquick-rag Works

## The Core Loop

```
Session starts → You work → Context fills → Auto-compact triggers
                                                    │
                                            PreCompact hook fires
                                                    │
                                    ┌───────────────┴───────────────┐
                                    │  pre-compact-export.sh reads  │
                                    │  the JSONL transcript from     │
                                    │  stdin hook payload            │
                                    └───────────────┬───────────────┘
                                                    │
                                    ┌───────────────┴───────────────┐
                                    │  Extracts user + assistant    │
                                    │  messages, strips tool noise  │
                                    └───────────────┬───────────────┘
                                                    │
                                    ┌───────────────┴───────────────┐
                                    │  Generates topic label via    │
                                    │  Haiku (10s) or local keyword │
                                    │  extraction fallback          │
                                    └───────────────┬───────────────┘
                                                    │
                                    ┌───────────────┴───────────────┐
                                    │  Saves structured Markdown    │
                                    │  Updates per-project INDEX.md │
                                    │  Rebuilds global indexes      │
                                    └───────────────────────────────┘
```

## Hook Payload

Claude Code sends JSON on stdin when the PreCompact hook fires:

```json
{
  "session_id": "abc123-def456-...",
  "trigger": "auto",
  "cwd": "/home/user/projects/my-app",
  "hook_event_name": "PreCompact",
  "transcript_path": "/home/user/.claude/projects/-home-user-projects-my-app/abc123.jsonl",
  "custom_instructions": ""
}
```

## Transcript Format

Claude Code stores sessions as newline-delimited JSON (`.jsonl`). Each line is one of:

| Type | Contains |
|------|----------|
| `user` | User messages (text + images) |
| `assistant` | Claude responses (text + tool_use blocks) |
| `system` | System prompts |
| `progress` | Internal state |
| `file-history-snapshot` | File state tracking |

ccquick-rag only extracts `user` and `assistant` entries, filtering tool_use blocks to one-line summaries.

## Topic Labeling Strategy

### Tier 1: Claude Haiku
```bash
echo "Generate a 3-5 word kebab-case topic label..." | claude -p --model haiku
```
- 10-second timeout
- Produces: `fix-auth-token-refresh`, `add-dark-mode-toggle`
- Costs fractions of a cent per label

### Tier 2: Local Keyword Extraction
- Takes first user message
- Removes stop words (I, am, the, is, it, etc.)
- Takes first 5 keywords, kebab-cases them
- Produces: `authentication-error-token`, `dark-mode-css`

### Tier 3: Fallback
- Uses `session-{first-8-chars-of-id}`
- Only triggers if message is empty/unparseable

## Index Structure

### Per-Project INDEX.md

Each project gets a table tracking its sessions:

```markdown
| Date | Topic | Trigger | Messages | Tools | Session |
|------|-------|---------|----------|-------|---------|
| 2025-02-08_14-30 | [fix-auth-bug](2025-02-08_14-30_fix-auth-bug.md) | auto | 12u/14a | 47 | `a1b2c3d4` |
```

### Global master-index.md

Groups all project indexes into one file, grouped by project name.

### Global by-topic.md

Cross-project topic index with keyword frequency analysis. Enables discovery like "which projects dealt with authentication?"

## Why Markdown?

- Claude Code's `Grep` tool searches it natively
- Claude Code's `Read` tool renders it perfectly
- Human-readable in any editor or GitHub
- No database, no server, no dependencies
- Git-friendly (text diffs, easy merging)

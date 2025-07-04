# Architecture

## System Overview

```
┌──────────────────────────────────────────────────────────────────┐
│                      Claude Code Session                         │
│  User works normally. Context fills up. Auto-compact at ~80%.    │
└──────────────┬───────────────────────────────────────────────────┘
               │ PreCompact hook fires (JSON on stdin)
               ▼
┌──────────────────────────────────────────────────────────────────┐
│                   pre-compact-export.sh                           │
│  1. Parse hook JSON payload (session_id, cwd, transcript_path)   │
│  2. Read JSONL transcript, extract user/assistant messages        │
│  3. Generate topic label (Haiku → keyword fallback → session-ID) │
│  4. Write structured Markdown export                             │
│  5. Update per-project INDEX.md                                  │
│  6. Trigger rebuild-index.sh                                     │
└──────────────┬───────────────────────────────────────────────────┘
               ▼
┌──────────────────────────────────────────────────────────────────┐
│                    Knowledge Base (Markdown)                      │
│                                                                  │
│  Per-Project:                                                    │
│    ~/.claude/projects/{slug}/session-exports/                    │
│      INDEX.md, 2025-02-08_14-30_fix-auth-bug.md, ...             │
│                                                                  │
│  Global:                                                         │
│    ~/.claude/knowledge/master-index.md                            │
│    ~/.claude/knowledge/by-topic.md                                │
└──────────────┬───────────────────────────────────────────────────┘
               ▼
┌──────────────────────────────────────────────────────────────────┐
│                    Retrieval (Claude Code)                        │
│  Grep tool searches session exports by keyword                   │
│  Read tool loads indexes and individual exports                  │
│  No vector DB, no embedding model, no server                    │
└──────────────────────────────────────────────────────────────────┘
```

## Components

### `src/pre-compact-export.sh` — Core Hook

The heart of the system. Receives JSON on stdin from Claude Code's PreCompact hook event. Reads the JSONL transcript, extracts messages, generates a topic label, writes a Markdown export, and updates the per-project index.

Key design: always exits 0, even on errors. A non-zero exit would block Claude Code's compaction.

### `src/search.sh` — Retrieval Layer

CLI search tool (`ccrag-search`). Searches across session exports, memory files, and knowledge indexes. Supports scope filtering (`--sessions`, `--memory`), project filtering (`--project`), context lines, and files-only mode.

Uses `grep` internally for pattern matching across Markdown files.

### `src/rebuild-index.sh` — Index Aggregator

Builds two global indexes from per-project data:
- `master-index.md` — all sessions grouped by project
- `by-topic.md` — cross-project topic index with keyword frequency

Called automatically after each export, can also run manually via `ccrag-rebuild`.

### `src/backfill.sh` — Historical Importer

Processes all existing JSONL transcripts through the export hook to populate the knowledge base with historical sessions. Supports `--no-haiku` (faster, local-only) and `--dry-run` modes.

### `install.sh` — Installer

Six-step process: verify prerequisites, create directories, copy scripts, create symlinks, wire PreCompact hook into `settings.json`, optionally backfill history.

### `uninstall.sh` — Clean Removal

Removes scripts, symlinks, hook config, and generated indexes. Preserves session export data (it's user data, not ours).

## Data Flow

```
JSONL transcript → pre-compact-export.sh → Markdown export + INDEX.md
                                         → rebuild-index.sh → master-index.md + by-topic.md
```

## Three-Layer Knowledge Hierarchy

```
Layer 1: CLAUDE.md          — always in context, core directives
Layer 2: Memory files       — persistent notes, loaded on demand
Layer 3: Session exports    — full history, searchable via Grep (this is what ccquick-rag adds)
```

## Dependencies

| Dependency | Role | Required |
|-----------|------|----------|
| Bash 4+ | Script runtime | Yes |
| jq | JSON parsing of JSONL transcripts and hook payloads | Yes |
| claude CLI | Haiku topic labeling | No (local fallback exists) |
| Claude Code | Hook system, target platform | Yes |

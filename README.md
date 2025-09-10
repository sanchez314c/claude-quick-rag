# ccquick-rag

**Zero-infrastructure RAG for Claude Code.**

Turn every Claude Code session into searchable, indexed knowledge — automatically. No databases, no embeddings, no servers. Just shell scripts and Claude's built-in tools.

## What It Does

Every time Claude Code compacts a conversation (automatically at ~80% context), ccquick-rag:

1. **Exports** the full session as a clean, readable Markdown file
2. **Labels** it with an AI-generated topic (via Claude Haiku) or local keyword extraction
3. **Indexes** it into per-project and global knowledge indexes
4. **Enables search** across all your session history from any project

The result: Claude Code can search its own past sessions when it gets stuck, encounters familiar errors, or needs context from previous work. **Your AI assistant remembers everything.**

## How It Works

```
┌─────────────────────────────────────────────────────────┐
│                    Claude Code Session                   │
│                                                         │
│  You work normally. Context fills up. Auto-compact      │
│  triggers at ~80%.                                      │
└────────────────────────┬────────────────────────────────┘
                         │ PreCompact Hook fires
                         ▼
┌─────────────────────────────────────────────────────────┐
│               pre-compact-export.sh                     │
│                                                         │
│  1. Reads JSONL transcript                              │
│  2. Extracts user/assistant messages                    │
│  3. Generates topic label (Haiku or local fallback)     │
│  4. Writes Markdown export + updates project INDEX.md   │
│  5. Triggers global index rebuild                       │
└────────────────────────┬────────────────────────────────┘
                         ▼
┌─────────────────────────────────────────────────────────┐
│                 Knowledge Base                          │
│                                                         │
│  ~/.claude/projects/{project}/session-exports/           │
│    ├── INDEX.md                                         │
│    ├── 2025-02-08_14-30_fix-auth-token-refresh.md       │
│    ├── 2025-02-07_09-15_add-dark-mode-toggle.md         │
│    └── ...                                              │
│                                                         │
│  ~/.claude/knowledge/                                    │
│    ├── master-index.md    (all sessions, all projects)  │
│    └── by-topic.md        (cross-project topic index)   │
└─────────────────────────────────────────────────────────┘
```

Claude Code's built-in `Grep` and `Read` tools can search this structure directly — **that's the RAG.** No vector database needed. The hierarchical Markdown structure IS the retrieval layer.

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) installed and configured
- `jq` (JSON processor) — `sudo apt install jq` or `brew install jq`
- Bash 4+
- Optional: `claude` CLI in PATH for AI-powered topic labeling

## Installation

```bash
git clone https://github.com/sanchez314c/claude-quick-rag.git
cd ccquick-rag
./install.sh
```

The installer will:

1. Verify Claude Code is installed
2. Copy scripts to `~/.claude/hooks/` and `~/.claude/knowledge/`
3. Create command aliases (`ccrag-search`, `ccrag-rebuild`, `ccrag-backfill`)
4. Wire the PreCompact hook into `~/.claude/settings.json`
5. Optionally backfill all your existing session history

### Install Options

```bash
./install.sh                # Full install with backfill
./install.sh --no-backfill  # Skip historical export (run later with ccrag-backfill)
./install.sh --no-haiku     # Use local topic extraction instead of AI labeling
```

## Usage

### It's Automatic

Once installed, ccquick-rag runs silently in the background. Every compaction triggers an export. You don't need to do anything.

### Tell Claude About It

For best results, add this to your project's `CLAUDE.md` or `~/.claude/CLAUDE.md`:

```markdown
## Session Knowledge Base

You have access to past session data that may contain valuable context. This includes
session exports and indexes stored under `~/.claude/projects/`.

### When to Search Past Sessions
Search past sessions proactively whenever prior context could help — when stuck,
encountering unexpected errors, unsure how to proceed, or working in an unfamiliar
area of the codebase.

### How to Search
**Session exports** (structured Markdown transcripts):
```
Grep with pattern="<search term>" path="~/.claude/projects/" glob="**/session-exports/*.md"
```

**Global indexes** (master index and topic index):
```
Read file_path="~/.claude/knowledge/master-index.md"
Read file_path="~/.claude/knowledge/by-topic.md"
```

Search for error messages, file paths, function names, commands, or keywords
related to the current task.
```

A complete example snippet is in [`examples/CLAUDE.md.snippet`](examples/CLAUDE.md.snippet).

### CLI Commands

```bash
# Search all session history
ccrag-search "authentication error"

# Search only session exports
ccrag-search "websocket timeout" --sessions

# Search only memory files
ccrag-search "database migration" --memory

# Filter to a specific project
ccrag-search "API endpoint" --project my-app

# Show more context around matches
ccrag-search "race condition" --context 10

# Just list matching files
ccrag-search "docker compose" --files-only

# Rebuild global indexes manually
ccrag-rebuild

# Backfill historical sessions
ccrag-backfill
ccrag-backfill --no-haiku    # Skip AI labeling
ccrag-backfill --dry-run     # Preview without exporting
```

## Architecture

### Three-Layer Knowledge Hierarchy

```
Layer 1: CLAUDE.md (always loaded into context)
  └── Core directives, project-specific instructions

Layer 2: Memory files (~/.claude/projects/{project}/memory/)
  └── Persistent notes, patterns, lessons learned
  └── Loaded on demand by Claude Code

Layer 3: Session exports (~/.claude/projects/{project}/session-exports/)
  └── Full conversation history, searchable via Grep
  └── This is what ccquick-rag adds
```

### File Structure

```
~/.claude/
├── hooks/
│   └── pre-compact-export.sh      # Core: fires on every compaction
├── knowledge/
│   ├── search.sh                   # Universal search tool
│   ├── rebuild-index.sh            # Global index aggregator
│   ├── backfill.sh                 # Historical session importer
│   ├── master-index.md             # Generated: all sessions by project
│   └── by-topic.md                 # Generated: cross-project topic index
├── settings.json                   # PreCompact hook configuration
└── projects/
    └── {project-slug}/
        └── session-exports/
            ├── INDEX.md             # Per-project session index
            ├── 2025-02-08_14-30_fix-auth-bug.md
            └── 2025-02-07_09-15_add-dark-mode.md
```

### Export Format

Each session export is a self-contained Markdown file:

```markdown
# Session: fix-auth-token-refresh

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

I'm getting a 401 error when the auth token expires...

---

## Assistant

The issue is in the token refresh logic...

> **Read** — `/src/auth/refresh.ts`
> **Edit** — `/src/auth/refresh.ts`

---
```

### Topic Labeling

ccquick-rag uses a two-tier strategy for generating topic labels:

1. **Claude Haiku** (default): Sends the first user messages to Haiku with a 10-second timeout. Produces labels like `fix-auth-token-refresh`, `add-dark-mode-toggle`, `debug-websocket-disconnect`.

2. **Local fallback**: If Haiku is unavailable or `--no-haiku` is set, extracts keywords from the first user message with stop-word removal. Produces labels like `authentication-error-token`, `dark-mode-css-variables`.

3. **Final fallback**: If all else fails, uses `session-{id}` as the label.

## Uninstallation

```bash
cd ccquick-rag
./uninstall.sh
```

This removes:
- Hook and knowledge scripts
- Command aliases
- PreCompact hook from `settings.json`
- Generated indexes

Your session export data is **preserved** — it's your data, not ours. The uninstaller tells you how to remove it manually if you want.

## How is This RAG?

Traditional RAG (Retrieval-Augmented Generation) uses:
- A vector database for storage
- Embedding models for indexing
- Similarity search for retrieval
- An LLM for generation

ccquick-rag achieves the same outcome with zero infrastructure:
- **Storage**: Markdown files on disk
- **Indexing**: Hierarchical Markdown indexes with topic labels
- **Retrieval**: Claude Code's built-in `Grep` and `Read` tools
- **Generation**: Claude Code itself

The key insight: Claude Code already has powerful file search tools. It just needs something worth searching. ccquick-rag gives it a structured, labeled, indexed knowledge base built from your actual work sessions.

## FAQ

**Does this slow down Claude Code?**
No. The PreCompact hook runs in milliseconds (local mode) or a few seconds (with Haiku labeling). It only fires during compaction events, not during normal usage.

**How much disk space does it use?**
Each session export is typically 10-50KB of Markdown. Even with hundreds of sessions, you're looking at single-digit megabytes.

**Does it work on macOS?**
Yes. Requires `jq` (`brew install jq`) and Bash 4+ (`brew install bash` if using the default macOS Bash 3.2).

**Does it work on Windows?**
Not natively. It requires a Bash environment (WSL, Git Bash, or Cygwin).

**Can I use it without Claude Haiku?**
Yes. Use `--no-haiku` during install or backfill. Local keyword extraction works well — you just get slightly less polished topic labels.

**What if I have hundreds of old sessions?**
Run `ccrag-backfill`. It processes all existing JSONL transcripts through the export hook. On a test run with 464 sessions, it completed in under 10 minutes with zero failures.

**Does it conflict with existing Claude Code hooks?**
No. The installer merges the PreCompact hook into your existing `settings.json` without touching other hooks.

## Contributing

Contributions welcome. This is a simple system by design — PRs that add complexity should justify the tradeoff.

## License

MIT — see [LICENSE](LICENSE).

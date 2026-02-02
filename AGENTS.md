# ccquick-rag — AI Assistant Context

## What This Project Is

Zero-infrastructure RAG (Retrieval-Augmented Generation) for Claude Code. Shell scripts that automatically export, index, and search Claude Code session history using Markdown files and built-in Grep/Read tools instead of vector databases.

## Tech Stack

- **Language**: Bash 4+ (pure shell, no Python/Node)
- **Dependencies**: `jq` (JSON processing), `claude` CLI (optional, for Haiku topic labeling)
- **Target Platform**: Linux, macOS (Windows via WSL only)
- **Integration**: Claude Code PreCompact hooks, `~/.claude/settings.json`

## Project Structure

```
src/
  pre-compact-export.sh   # Core hook — fires on compaction, exports session to Markdown
  search.sh               # Knowledge base search with scope/project filtering
  backfill.sh             # Historical session importer
  rebuild-index.sh        # Global index aggregator (master-index.md + by-topic.md)
install.sh                # Installer — copies scripts, creates symlinks, wires hook
uninstall.sh              # Clean removal without touching session data
examples/
  CLAUDE.md.snippet       # Example CLAUDE.md section for teaching Claude to search
```

## Key Architecture Decisions

- Markdown files ARE the retrieval layer — Claude Code's Grep/Read tools search them natively
- Three-tier topic labeling: Haiku AI > local keyword extraction > session-ID fallback
- Three-layer knowledge hierarchy: CLAUDE.md > memory files > session exports
- Hook scripts must exit 0 even on soft failures to avoid blocking Claude Code
- All JSON parsing uses `jq`, never sed/grep on JSON

## Build & Run

No build step. Scripts are plain Bash.

```bash
./install.sh                # Install with backfill
./install.sh --no-backfill  # Install without historical export
./install.sh --no-haiku     # Use local topic extraction
./uninstall.sh              # Clean removal
```

## Testing

```bash
# Simulate a compaction event
echo '{"session_id":"test","trigger":"manual","cwd":"/tmp","hook_event_name":"PreCompact","transcript_path":"/path/to/test.jsonl"}' \
  | ~/.claude/hooks/pre-compact-export.sh

# Search
ccrag-search "query"

# Dry-run backfill
ccrag-backfill --dry-run --no-haiku
```

## Conventions

- `set -u` in every script (catches unbound variables)
- ANSI color output using RED/GREEN/YELLOW/CYAN/BOLD/DIM/RESET pattern
- Hook scripts always exit 0 on soft failures
- `CLAUDE_DIR` env var overrides default `~/.claude` path

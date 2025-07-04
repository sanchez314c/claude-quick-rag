# Development

## Dev Environment Setup

No build tools required. Clone and edit.

```bash
git clone https://github.com/sanchez314c/claude-quick-rag.git
cd ccquick-rag
```

Requirements:
- Bash 4+
- `jq`
- Claude Code installed (for integration testing)
- A text editor

## Project Structure

```
ccquick-rag/
├── src/
│   ├── pre-compact-export.sh   # Core: PreCompact hook
│   ├── search.sh               # CLI: knowledge base search
│   ├── backfill.sh             # CLI: historical session importer
│   └── rebuild-index.sh        # CLI: global index rebuilder
├── install.sh                  # Installer
├── uninstall.sh                # Uninstaller
├── examples/
│   └── CLAUDE.md.snippet       # Example CLAUDE.md integration
├── docs/                       # Documentation
└── archive/                    # Archived/merged docs
```

## Testing

No automated test framework. Test against a real Claude Code installation.

### Install from working copy
```bash
./install.sh --no-backfill
```

### Simulate a compaction event
```bash
echo '{"session_id":"test-id-1234","trigger":"manual","cwd":"/tmp","hook_event_name":"PreCompact","transcript_path":"/path/to/test.jsonl","custom_instructions":""}' \
  | ~/.claude/hooks/pre-compact-export.sh
```

### Test search
```bash
ccrag-search "your query"
ccrag-search "error" --sessions
ccrag-search "fix" --project my-app
```

### Test backfill
```bash
ccrag-backfill --dry-run --no-haiku
```

### Verify index rebuild
```bash
ccrag-rebuild
cat ~/.claude/knowledge/master-index.md
```

## Code Conventions

- **Bash 4+** syntax only
- **`set -u`** in every script (catches unbound variables)
- **POSIX-compatible** where possible, Bash-specific only when needed
- **`jq`** for all JSON parsing. Never sed/grep on JSON
- **Color output** using ANSI codes: `RED`, `GREEN`, `YELLOW`, `CYAN`, `BOLD`, `DIM`, `RESET`
- **Exit codes**: 0 on success, non-zero on unrecoverable errors
- **Hook scripts** must exit 0 even on soft failures (non-zero blocks Claude Code)
- **`CLAUDE_DIR`** env var overrides default `~/.claude` path in all scripts

## Making Changes

1. Edit scripts in `src/`
2. Install from working copy: `./install.sh --no-backfill`
3. Test the changed functionality
4. Update CHANGELOG.md
5. Commit and PR

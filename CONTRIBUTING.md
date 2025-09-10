# Contributing to ccquick-rag

Contributions are welcome. This is a simple system by design — keep that in mind before opening a PR.

## Philosophy

ccquick-rag works because it's small and has zero infrastructure. PRs that add complexity (databases, embedding models, servers, heavy dependencies) need to justify the tradeoff against that core value. Shell scripts and Markdown are the stack. That's intentional.

## Dev Setup

No build step. Just clone and run.

```bash
git clone https://github.com/sanchez314c/claude-quick-rag.git
cd ccquick-rag
```

Requirements:
- Bash 4+
- `jq` installed
- Claude Code installed (for full testing)

## Testing Your Changes

The scripts install to `~/.claude/` — test against a real Claude Code environment:

```bash
# Install from your working copy
./install.sh --no-backfill

# Manually trigger an export (simulate a compaction)
echo '{"session_id":"test-id-1234","trigger":"manual","cwd":"/tmp","hook_event_name":"PreCompact","transcript_path":"/path/to/test.jsonl","custom_instructions":""}' \
  | ~/.claude/hooks/pre-compact-export.sh

# Test search
ccrag-search "your query"

# Test backfill dry run
ccrag-backfill --dry-run --no-haiku
```

## Code Conventions

- Bash 4+ syntax only
- `set -u` in every script (catches unbound variables)
- POSIX-compatible where possible, Bash-specific only when needed
- Color output using ANSI codes (RED, GREEN, YELLOW, CYAN, BOLD, DIM, RESET pattern)
- `jq` for all JSON parsing — never `sed`/`grep` JSON
- All scripts should exit 0 on success, non-zero on unrecoverable errors
- Hook scripts (`pre-compact-export.sh`) must exit 0 even on soft failures to avoid blocking Claude Code

## PR Process

1. Fork, create a feature branch (`git checkout -b feat/your-thing`)
2. Make your changes
3. Test against a real Claude Code install
4. Update CHANGELOG.md with what you changed
5. Open a PR using the PR template
6. Keep PRs focused — one thing per PR

## What We're Looking For

- Bug fixes with reproduction steps
- Performance improvements to the export/search pipeline
- Better local topic extraction (the keyword fallback could be smarter)
- macOS/Windows compatibility fixes
- Documentation improvements

## What We're NOT Looking For

- Vector databases or embedding models
- External API dependencies beyond the optional Claude Haiku call
- Python/Node.js rewrites
- Features that require always-on background processes

See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) for community standards.

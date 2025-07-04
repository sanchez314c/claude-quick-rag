# Quick Start

Get ccquick-rag running in under 2 minutes.

## Steps

```bash
# 1. Make sure jq is installed
jq --version || sudo apt install jq  # or: brew install jq

# 2. Clone
git clone https://github.com/sanchez314c/claude-quick-rag.git
cd ccquick-rag

# 3. Install
./install.sh --no-backfill

# 4. Verify
ccrag-search "test"
```

## What Happens Next

Every time Claude Code compacts a conversation (automatically at ~80% context), your session gets exported as a searchable Markdown file.

## Optional: Backfill History

```bash
ccrag-backfill --no-haiku
```

This exports all your existing Claude Code sessions into the knowledge base.

## Optional: Tell Claude About It

Add the content from `examples/CLAUDE.md.snippet` to your `~/.claude/CLAUDE.md` so Claude knows how to search past sessions.

## You Should See

- Session exports appearing in `~/.claude/projects/{project}/session-exports/` after compaction events
- `ccrag-search "keyword"` returning matches across your session history
- Global indexes at `~/.claude/knowledge/master-index.md` and `~/.claude/knowledge/by-topic.md`

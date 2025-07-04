# Installation

## Prerequisites

| Requirement | Version | Check Command |
|------------|---------|---------------|
| Claude Code | Any | `claude --version` |
| Bash | 4.0+ | `bash --version` |
| jq | Any | `jq --version` |
| claude CLI | Any (optional) | `which claude` |

### Installing Prerequisites

**jq:**
```bash
# Debian/Ubuntu
sudo apt install jq

# macOS
brew install jq
```

**Bash 4+ (macOS only — Linux ships with 4+ by default):**
```bash
brew install bash
```

## Installation Steps

```bash
git clone https://github.com/sanchez314c/claude-quick-rag.git
cd ccquick-rag
./install.sh
```

### Install Options

| Flag | Effect |
|------|--------|
| `--no-backfill` | Skip exporting historical sessions (run later with `ccrag-backfill`) |
| `--no-haiku` | Use local keyword extraction instead of Claude Haiku for topic labels |
| `--help` | Show help |

```bash
./install.sh                # Full install with backfill
./install.sh --no-backfill  # Skip historical export
./install.sh --no-haiku     # Local-only topic labeling
```

## What the Installer Does

1. **Verifies prerequisites** — checks for `~/.claude/` directory, `jq`, and `claude` CLI
2. **Creates directories** — `~/.claude/hooks/` and `~/.claude/knowledge/`
3. **Copies scripts** — `pre-compact-export.sh` to hooks, search/rebuild/backfill to knowledge
4. **Creates symlinks** — `ccrag-search`, `ccrag-rebuild`, `ccrag-backfill` in `~/.local/bin/`
5. **Wires hook** — adds PreCompact hook entry to `~/.claude/settings.json` (merges, doesn't overwrite)
6. **Backfills** — optionally exports all existing session transcripts (runs in background)

## Verification

After installation:

```bash
# Check scripts are installed
ls -la ~/.claude/hooks/pre-compact-export.sh
ls -la ~/.claude/knowledge/search.sh

# Check symlinks
which ccrag-search

# Check hook is wired
cat ~/.claude/settings.json | jq '.hooks.PreCompact'

# Test search (may return no results if no sessions exported yet)
ccrag-search "test"
```

## PATH Setup

If `ccrag-search` isn't found after install, add `~/.local/bin` to your PATH:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

## Uninstallation

```bash
cd ccquick-rag
./uninstall.sh
```

Removes scripts, symlinks, hook config, and generated indexes. Your session export data is preserved.

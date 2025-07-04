# Troubleshooting

## Installation Issues

### `ccrag-search` command not found

`~/.local/bin` is not in your PATH. Fix:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Installer says "Claude Code directory not found"

Claude Code hasn't been initialized. Install and run Claude Code first:
- https://docs.anthropic.com/en/docs/claude-code

The installer looks for `~/.claude/` by default. Override with `CLAUDE_DIR=/path/to/claude ./install.sh`.

### Installer says "jq is required"

Install jq:
```bash
# Debian/Ubuntu
sudo apt install jq

# macOS
brew install jq
```

## Export Issues

### Sessions not being exported automatically

1. Check the hook is wired:
   ```bash
   cat ~/.claude/settings.json | jq '.hooks.PreCompact'
   ```
   Should show an entry pointing to `~/.claude/hooks/pre-compact-export.sh`.

2. Check the hook script exists and is executable:
   ```bash
   ls -la ~/.claude/hooks/pre-compact-export.sh
   ```

3. Check Claude Code fires PreCompact hooks. Compaction happens automatically at ~80% context usage. Short sessions may never trigger it.

### Export files are empty or malformed

The JSONL transcript may not contain parseable messages. Check the transcript:
```bash
head -5 ~/.claude/projects/{slug}/{session-id}.jsonl | jq .
```

If `jq` fails on the transcript, the file may be corrupted.

### Topic labels are just "session-XXXXXXXX"

This means both Haiku and local keyword extraction failed. Common causes:
- The session's first user message was very short or empty
- `claude` CLI not in PATH and local fallback produced a label shorter than 3 characters

## Search Issues

### "No searchable knowledge base found"

No session exports exist yet. Either:
- Run `ccrag-backfill` to export historical sessions
- Wait for a compaction event to trigger the first auto-export

### Search returns no results but exports exist

Check that you're searching in the right scope:
```bash
# Search everything (default)
ccrag-search "query"

# Don't accidentally limit scope
ccrag-search "query" --sessions    # only session exports
ccrag-search "query" --memory      # only memory files
```

Also check that your search term appears in the Markdown content (search is case-insensitive).

## Backfill Issues

### Backfill skips all sessions

The backfill script skips sessions that already have exports. If you want to re-export, delete the existing Markdown files:
```bash
rm ~/.claude/projects/{slug}/session-exports/*.md
ccrag-backfill
```

### Backfill is slow

With `--no-haiku`, backfill runs at full speed (no API calls). Without it, there's a 1-second delay between sessions to avoid rate-limiting the Haiku API.

## macOS Issues

### "syntax error near unexpected token" in Bash scripts

You're running macOS's default Bash 3.2. Install Bash 4+:
```bash
brew install bash
```

Then either run the scripts with the new bash (`/usr/local/bin/bash install.sh`) or update your default shell.

## General Debugging

### Check installed file locations
```bash
ls -la ~/.claude/hooks/pre-compact-export.sh
ls -la ~/.claude/knowledge/search.sh
ls -la ~/.claude/knowledge/rebuild-index.sh
ls -la ~/.claude/knowledge/backfill.sh
ls -la ~/.local/bin/ccrag-*
```

### Check settings.json
```bash
cat ~/.claude/settings.json | jq .
```

### Manually trigger an export
```bash
echo '{"session_id":"debug-test","trigger":"manual","cwd":"/tmp","hook_event_name":"PreCompact","transcript_path":"/path/to/existing.jsonl"}' \
  | ~/.claude/hooks/pre-compact-export.sh
```

### Check backfill log
```bash
cat /tmp/ccrag-backfill.log
```

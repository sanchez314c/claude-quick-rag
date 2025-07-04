# Learnings

Development insights and gotchas discovered while building ccquick-rag.

## Hook Scripts Must Exit 0

Claude Code blocks compaction if a PreCompact hook exits non-zero. This means `pre-compact-export.sh` must handle all errors gracefully and always exit 0, even if the export fails. Soft failures are logged but never propagated.

## JSONL Parsing Quirks

Claude Code's JSONL transcripts aren't always clean. Some entries have nested content arrays, some have images, some have tool_use blocks with deeply nested input objects. The jq filters need to handle all these cases without crashing.

The `// empty` pattern in jq is essential for optional fields.

## Topic Labeling Timeout

The Haiku API call has a 10-second timeout. Without it, a slow or unresponsive API would block compaction indefinitely. The timeout was chosen to be long enough for Haiku (which responds in 1-2 seconds normally) but short enough to fail fast.

## Local Keyword Extraction

Stop-word removal for local topic labeling is English-only and uses a hardcoded list. It works well enough for code-related conversations but produces poor labels for non-English sessions. The stop-word list was tuned for developer conversations.

## Settings.json Merging

The installer uses `jq -s '.[0] * .[1]'` to merge the hook config into existing settings. This does a shallow merge, which works for the current settings structure but could cause issues if Claude Code's settings format becomes deeply nested. Deep merge (`*`) in jq is recursive for objects but replaces arrays entirely.

## Symlink Strategy

Symlinks in `~/.local/bin/` point to `~/.claude/knowledge/` scripts. This means updates via the installer automatically propagate to the CLI commands without re-symlinking. But it also means if someone moves `~/.claude/`, the symlinks break.

## Backfill Deduplication

The backfill script checks for existing exports by grepping for the session ID in Markdown files. This is a linear scan and gets slower with thousands of exports. Not a problem in practice (tested with 464 sessions), but worth knowing.

## Index Rebuild Performance

`rebuild-index.sh` reads every per-project INDEX.md and every export filename. On large knowledge bases, this could be slow. Currently runs after every single export, which is fine because individual exports take longer than the rebuild. But if batch operations become common, it should be batched too.

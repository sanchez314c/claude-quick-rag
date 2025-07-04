# Frequently Asked Questions

## Performance

**Does this slow down Claude Code?**

No. The PreCompact hook runs in milliseconds (local mode) or a few seconds (with Haiku labeling). It only fires during compaction events, not during normal usage.

**How much disk space does it use?**

Each session export is typically 10-50KB of Markdown. Even with hundreds of sessions, you're looking at single-digit megabytes.

## Compatibility

**Does it work on macOS?**

Yes. Requires `jq` (`brew install jq`) and Bash 4+ (`brew install bash` if using the default macOS Bash 3.2).

**Does it work on Windows?**

Not natively. It requires a Bash environment (WSL, Git Bash, or Cygwin).

**What Bash version do I need?**

Bash 4.0 or later. Linux distributions ship with 4+ by default. macOS ships with 3.2, so you'll need `brew install bash`.

## Configuration

**Can I use it without Claude Haiku?**

Yes. Use `--no-haiku` during install or backfill. Local keyword extraction works well. You just get slightly less polished topic labels.

**Where does it store data?**

Session exports go to `~/.claude/projects/{project-slug}/session-exports/`. Global indexes go to `~/.claude/knowledge/`. All local, nothing external.

**Does it conflict with existing Claude Code hooks?**

No. The installer merges the PreCompact hook into your existing `settings.json` without touching other hooks.

## Historical Data

**What if I have hundreds of old sessions?**

Run `ccrag-backfill`. It processes all existing JSONL transcripts through the export hook. On a test run with 464 sessions, it completed in under 10 minutes with zero failures.

**Can I re-export sessions?**

The backfill script skips sessions that have already been exported (it checks for the session ID in existing exports). To force re-export, delete the session's Markdown file from the session-exports directory and run backfill again.

## Usage

**How does Claude Code actually search the exports?**

Claude Code has built-in `Grep` and `Read` tools. When you tell it about the knowledge base (via CLAUDE.md), it can grep through the Markdown exports the same way it greps through source code. That's the retrieval mechanism. No vector database needed.

**Do I need to do anything after installing?**

No. Once installed, exports happen automatically on every compaction. For best results, add the snippet from `examples/CLAUDE.md.snippet` to your CLAUDE.md so Claude knows how to search the knowledge base.

## Uninstallation

**What happens when I uninstall?**

The uninstaller removes scripts, symlinks, hook config, and generated indexes. Your session export data is preserved. The uninstaller tells you how to remove it manually if you want to.

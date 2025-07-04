# Tech Stack

## Runtime

| Technology | Version | Purpose |
|-----------|---------|---------|
| Bash | 4.0+ | Script runtime, all logic |
| jq | Any | JSON parsing of JSONL transcripts and hook payloads |

## Optional

| Technology | Version | Purpose |
|-----------|---------|---------|
| claude CLI | Any | AI-powered topic labeling via Haiku model |

## Target Platform

| Platform | Support |
|----------|---------|
| Linux | Full support |
| macOS | Full support (requires Bash 4+ via Homebrew) |
| Windows | WSL, Git Bash, or Cygwin only |

## Integration

| System | Integration Point |
|--------|------------------|
| Claude Code | PreCompact hook in `~/.claude/settings.json` |
| Claude Code Grep tool | Searches Markdown exports natively |
| Claude Code Read tool | Reads exports and indexes natively |

## Why This Stack

**Bash over Python/Node:** Zero dependencies beyond what's already on every developer machine. No virtual environments, no package managers, no node_modules. The scripts are small enough (under 200 lines each) that Bash is the right tool.

**jq over sed/grep for JSON:** JSONL transcripts are structured data. Parsing JSON with regex is fragile and error-prone. jq handles nested structures, type filtering, and edge cases correctly.

**Markdown over SQLite/databases:** Claude Code already has tools that search and read text files. Markdown is the native format for those tools. Adding a database would mean adding a query layer, which defeats the zero-infrastructure goal.

**Haiku over local-only labeling:** Haiku produces better topic labels ("fix-auth-token-refresh" vs "authentication-error-token"). But it's optional because the system must work offline and without API access.

## File Formats

| Format | Used For |
|--------|----------|
| `.sh` | All scripts |
| `.md` | Session exports, indexes, documentation |
| `.jsonl` | Claude Code session transcripts (input, not generated) |
| `.json` | Claude Code settings (modified by installer) |

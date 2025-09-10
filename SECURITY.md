# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| v1.0.x | Yes |

## Reporting a Vulnerability

If you find a security issue, please report it responsibly:

1. **Do not** open a public GitHub issue for security bugs
2. Email the maintainer or use GitHub's Security Advisory feature
3. Include steps to reproduce, impact assessment, and any suggested fix
4. You should receive a response within 72 hours

## Security Considerations

### File System Access

ccquick-rag reads Claude Code session transcripts (`.jsonl` files) from `~/.claude/projects/`. These transcripts may contain sensitive information from your coding sessions. The exported Markdown files inherit that sensitivity.

- Session exports are stored in `~/.claude/projects/{project}/session-exports/`
- Global indexes are stored in `~/.claude/knowledge/`
- All data stays local to your machine. Nothing is sent externally.

### Hook Execution

The PreCompact hook (`pre-compact-export.sh`) runs automatically during Claude Code compaction events. It:

- Reads JSON from stdin (hook payload)
- Reads the JSONL transcript file referenced in the payload
- Optionally calls `claude -p --model haiku` for topic labeling (with a 10-second timeout)
- Writes Markdown files to disk

The hook does not make network requests except the optional Haiku API call through the `claude` CLI.

### Settings Modification

The installer modifies `~/.claude/settings.json` to register the PreCompact hook. It uses `jq` to merge safely and does not overwrite existing hooks. The uninstaller removes only the ccquick-rag hook entry.

### Dependencies

- `jq` — well-established JSON processor, no known active vulnerabilities
- `claude` CLI (optional) — official Anthropic tool
- No other external dependencies

### Best Practices

- Review session exports before committing them to version control (they may contain secrets from your sessions)
- Add `session-exports/` to `.gitignore` in projects where transcript data should stay private
- The `--no-haiku` flag prevents any external API calls during export

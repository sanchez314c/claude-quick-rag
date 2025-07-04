# TODO

## Known Issues

- `src/search.sh` header comment has `your-username` instead of `sanchez314c` in the GitHub URL
- `src/pre-compact-export.sh` header comment has `your-username` instead of `sanchez314c`
- `src/backfill.sh` header comment has `your-username` instead of `sanchez314c`
- `src/rebuild-index.sh` header comment has `your-username` instead of `sanchez314c`
- Local keyword extraction stop-word list is English-only

## Planned Features

- [ ] Fuzzy search support (approximate matching for typos)
- [ ] Date range filtering in search (`--after 2025-01-01 --before 2025-02-01`)
- [ ] Export size limits (truncate very large sessions to avoid huge Markdown files)
- [ ] Session tagging (manually add tags to exports for better discovery)
- [ ] PostCompact hook support (export after compaction with the summary)

## Technical Debt

- Backfill deduplication uses linear grep scan (could be slow with thousands of exports)
- `rebuild-index.sh` runs after every single export (should batch for bulk operations)
- No automated test suite (testing is manual against real Claude Code)
- Settings.json merging uses shallow jq merge (could break with deeply nested future settings)

## Nice-to-Haves

- [ ] Zsh compatibility without requiring Bash
- [ ] Fish shell support
- [ ] Export format options (JSON, plain text)
- [ ] Integration with other AI coding tools beyond Claude Code
- [ ] Session diff tool (compare two sessions)
- [ ] Analytics dashboard (most-searched topics, session frequency)

# Deployment

## Distribution Model

ccquick-rag is distributed as source via GitHub. Users clone the repo and run the installer.

## Release Process

1. Update version in `CHANGELOG.md`
2. Update `VERSION_MAP.md` with new version entry
3. Commit changes: `git commit -m "chore: bump to vX.Y.Z"`
4. Tag the release: `git tag vX.Y.Z`
5. Push with tags: `git push origin main --tags`
6. Create a GitHub Release from the tag with release notes from CHANGELOG

## Installation Targets

The installer deploys to:

| Target | Files |
|--------|-------|
| `~/.claude/hooks/` | `pre-compact-export.sh` |
| `~/.claude/knowledge/` | `search.sh`, `rebuild-index.sh`, `backfill.sh` |
| `~/.local/bin/` | `ccrag-search`, `ccrag-rebuild`, `ccrag-backfill` (symlinks) |
| `~/.claude/settings.json` | PreCompact hook entry (merged into existing config) |

## Generated Data Locations

| Path | Content |
|------|---------|
| `~/.claude/projects/{slug}/session-exports/` | Per-project Markdown exports + INDEX.md |
| `~/.claude/knowledge/master-index.md` | Global session index |
| `~/.claude/knowledge/by-topic.md` | Cross-project topic index |

## Post-Install Verification

```bash
ls -la ~/.claude/hooks/pre-compact-export.sh
which ccrag-search
cat ~/.claude/settings.json | jq '.hooks.PreCompact'
ccrag-search "test"
```

## Rollback

Run `./uninstall.sh` for clean removal. Session export data is preserved.

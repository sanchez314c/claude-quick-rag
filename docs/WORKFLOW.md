# Development Workflow

## Branching Strategy

- `main` — stable, release-ready code
- `feat/*` — feature branches for new functionality
- `fix/*` — bug fix branches

## Development Cycle

1. Fork the repo (external contributors) or create a feature branch
2. Make changes in `src/`
3. Install from working copy: `./install.sh --no-backfill`
4. Test against a real Claude Code environment
5. Update `CHANGELOG.md`
6. Open a PR using the PR template

## Commit Conventions

Use conventional commits:

```
feat: add fuzzy search support
fix: handle empty JSONL transcripts gracefully
docs: update installation instructions for macOS
chore: update .gitignore
```

## Release Cycle

Releases are tagged on `main`. No fixed schedule. Releases happen when meaningful changes accumulate.

1. Update `CHANGELOG.md` with new version section
2. Update `VERSION_MAP.md`
3. Commit: `chore: bump to vX.Y.Z`
4. Tag: `git tag vX.Y.Z`
5. Push: `git push origin main --tags`
6. Create GitHub Release from tag

## CI/CD

No CI/CD pipeline currently. Testing is manual against real Claude Code installations.

## Code Review

- Keep PRs focused (one thing per PR)
- Test against a real Claude Code install before submitting
- Justify any new dependencies (the project is intentionally dependency-free)
- Hook scripts must always exit 0 on soft failures

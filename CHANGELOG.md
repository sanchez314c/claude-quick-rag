# Changelog

All notable changes to ccquick-rag are documented here.

---

## v1.0.0 — 2026-03-07

### Initial Release

- `src/pre-compact-export.sh` — PreCompact hook that fires on every Claude Code compaction, exports full session to labeled Markdown, and updates per-project INDEX.md
- `src/search.sh` — Knowledge base search with scope filtering (sessions, memory), project filtering, context lines, and files-only mode
- `src/backfill.sh` — Historical backfill tool to export all existing JSONL transcripts into the knowledge base
- `install.sh` — Installer: verifies prerequisites, copies scripts to `~/.claude/`, creates `ccrag-search`, `ccrag-rebuild`, `ccrag-backfill` symlinks, wires PreCompact hook into `settings.json`
- `uninstall.sh` — Clean removal of all scripts, aliases, and hook config without touching session export data
- `examples/CLAUDE.md.snippet` — Example CLAUDE.md section for teaching Claude Code how to search its own knowledge base
- Two-tier topic labeling: Claude Haiku (10-second timeout) with local keyword extraction fallback
- Three-layer knowledge hierarchy: CLAUDE.md → memory files → session exports
- Global indexes: `master-index.md` (all sessions by project), `by-topic.md` (cross-project topic clustering)

### Security Audit & Remediation (repo-audit) — 2026-03-13

- **CRITICAL FIX**: pre-compact-export.sh: Replaced double-quoted echo with printf %s to prevent shell command injection via USER_MSGS from JSONL transcripts
- **CRITICAL FIX**: search.sh: Added -F (fixed-string) and -- (end-of-options) to all grep calls, preventing regex injection and option injection via user queries
- **CRITICAL FIX**: backfill.sh: Replaced string-interpolated JSON payload with jq -n --arg for safe JSON construction, preventing injection via filenames
- **HIGH FIX**: pre-compact-export.sh: Added SESSION_ID format validation (hex/UUID only) to prevent path traversal
- **HIGH FIX**: pre-compact-export.sh: Added flock-based locking and mktemp for atomic INDEX.md updates, preventing TOCTOU race conditions
- **HIGH FIX**: search.sh: Added integer validation for --context parameter
- **HIGH FIX**: rebuild-index.sh: Replaced grep -oP (Perl regex, GNU-only) with grep -oE (POSIX extended) for macOS compatibility
- **HIGH FIX**: rebuild-index.sh: Added trap for mktemp cleanup on abnormal exit
- **HIGH FIX**: rebuild-index.sh: Replaced xargs -I{} basename with while-read loop (eliminates N+1 process spawning)
- **HIGH FIX**: install.sh: Resolved tilde ~ in hook command path to $CLAUDE_DIR for reliable hook execution
- **HIGH FIX**: install.sh: Replaced shallow jq merge with additive array merge to preserve existing PreCompact hooks
- **HIGH FIX**: install.sh: Added settings.json backup before modification
- **HIGH FIX**: uninstall.sh: Changed from nuclear del(.hooks.PreCompact) to surgical removal of only ccquick-rag hook entries
- **HIGH FIX**: uninstall.sh: Added settings.json backup before modification
- **HIGH FIX**: All src/*.sh: Fixed GitHub URLs from placeholder "your-username" to "sanchez314c"
- Generated AUDIT_REPORT.md with full forensic findings (3 CRITICAL, 13 HIGH, 12 MEDIUM, 8 LOW, 4 INFO)

### Repository Compliance (repo-prep) — 2026-03-13

- Created .editorconfig for consistent code formatting
- Created run-source-linux.sh, run-source-mac.sh, run-source-windows.bat
- Created archive/, resources/icons/, tests/, legacy/ directories with .gitkeep
- Created timestamped backup in archive/
- Expanded .gitignore with full pattern set (OS junk, IDE, build, secrets, archive, legacy)
- Synced AGENTS.md with CLAUDE.md
- Set executable permissions on all .sh scripts

### Documentation Standardization v2 — 2026-03-13

- Expanded documentation to full 27-file portfolio standard
- Created: VERSION_MAP.md, CLAUDE.md, AGENTS.md, CODE_OF_CONDUCT.md, SECURITY.md
- Created GitHub templates: bug_report.md, feature_request.md, PULL_REQUEST_TEMPLATE.md
- Created docs/: README.md (index), ARCHITECTURE.md, INSTALLATION.md, DEVELOPMENT.md, API.md, BUILD_COMPILE.md, DEPLOYMENT.md, FAQ.md, TROUBLESHOOTING.md, TECHSTACK.md, WORKFLOW.md, QUICK_START.md, LEARNINGS.md, PRD.md, TODO.md
- All documentation derived from actual source code analysis, zero boilerplate

### Documentation Standardization v1 — 2026-03-07

- Initial documentation standardization (15-file suite)
- Created CHANGELOG.md, CONTRIBUTING.md
- Merged docs/how-it-works.md into docs/ARCHITECTURE.md
- Fixed LICENSE copyright holder to Jason Paul Michaels
- Fixed GitHub clone URL in README.md (your-username to sanchez314c)

# Build & Compile

## Not Applicable

ccquick-rag has no build step. It's pure Bash shell scripts that run directly.

There is no:
- Compilation
- Transpilation
- Bundling
- Minification
- Package building

## "Build" Process

The closest thing to a build is the install step:

```bash
./install.sh
```

This copies scripts to `~/.claude/hooks/` and `~/.claude/knowledge/`, creates symlinks in `~/.local/bin/`, and wires the PreCompact hook into `~/.claude/settings.json`.

## Distribution

The project is distributed as source. Users clone and run the installer.

```bash
git clone https://github.com/sanchez314c/claude-quick-rag.git
cd ccquick-rag
./install.sh
```

No compiled binaries, no packages, no containers.

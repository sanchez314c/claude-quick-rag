# Product Requirements Document

## What This Project Is

ccquick-rag is a zero-infrastructure RAG (Retrieval-Augmented Generation) system for Claude Code. It automatically captures, indexes, and makes searchable every Claude Code conversation session.

## Why It Exists

Claude Code loses context when conversations compact or end. Previous sessions contain valuable debugging steps, architectural decisions, and solutions that could save time in future sessions. Without ccquick-rag, that knowledge disappears.

Traditional RAG systems require vector databases, embedding models, and servers. ccquick-rag achieves the same goal with shell scripts and Markdown files, using Claude Code's built-in Grep and Read tools as the retrieval mechanism.

## Target Users

- Claude Code power users who work across multiple projects
- Developers who want their AI assistant to remember past sessions
- Teams who want searchable session history without infrastructure overhead

## Core Features

1. **Automatic Session Export** — PreCompact hook captures every session before compaction
2. **Smart Topic Labeling** — Haiku AI or local keyword extraction generates meaningful file names
3. **Universal Search** — CLI tool searches across all projects, sessions, and memory files
4. **Historical Backfill** — Import all existing sessions into the knowledge base
5. **Global Indexes** — Master index and topic index for cross-project discovery
6. **Clean Install/Uninstall** — Non-destructive setup and teardown

## Non-Goals

- No vector databases or embedding models
- No always-on background processes
- No external API dependencies beyond optional Haiku
- No web UI or dashboard
- No multi-user or team features
- No Python/Node.js rewrites

## Success Criteria

- Zero impact on Claude Code performance during normal usage
- Export completes in under 5 seconds per session
- Search returns results in under 1 second
- Backfill handles 500+ sessions without failures
- Works on Linux and macOS without modification
- Install takes under 1 minute

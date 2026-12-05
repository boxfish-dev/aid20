# 0013: AGENTS.md is the single source of agent instructions

- Status: accepted
- Date: 2026-11-30

## Context
The owner works mainly with Claude Code in VS Code, and may use other agents later. Each tool has its own instruction file format; duplicating rules across them drifts. Claude Code reads `CLAUDE.md`; its native `AGENTS.md` support is a fallback that may not apply when a `CLAUDE.md` exists.

## Decision
Root `AGENTS.md` holds all agent instructions; nested `AGENTS.md` files scope rules to an area (`infra/`, `packages/engine/`). Every `AGENTS.md` has a sibling `CLAUDE.md` containing only `@AGENTS.md`, and the root `AGENTS.md` lists the nested files explicitly. Feature specs live in `docs/milestones/<name>/{requirements,design,tasks}.md`, plain Markdown any agent can follow. Tool-specific files are added only for tool-specific features (e.g. prompt files, skills) and must not restate rules.

## Consequences
One place to update. Keep `AGENTS.md` files short, since they're always loaded into context.

# 0001: TypeScript monorepo with pnpm workspaces

- Status: accepted
- Date: 2026-11-30

## Context
The engine must run in the browser (instant sheets and what-ifs) and on the server (authoritative validation). The owner is an experienced React/TypeScript developer. The chosen CEL library is JavaScript.

## Decision
One repo, TypeScript everywhere (strict), pnpm workspaces, Node 22 LTS. Biome for lint/format, Vitest for tests. No build orchestrator (Turborepo/Nx) until build times justify one.

## Consequences
Shared types between engine, UI, API and compiler with no codegen. The compiler is also TypeScript; revisit if Python-only tooling becomes necessary for PDF work.

# AGENTS.md: aid20

Instructions for AI coding agents (primarily Claude Code in VS Code; others welcome). This is the **single source of truth** for agent instructions. Tool-specific files (`CLAUDE.md`) only import these. Nested `AGENTS.md` files add rules for their area, and **you must read them before changing files there**:
- `infra/AGENTS.md`: Terraform rules (including: never apply)
- `packages/engine/AGENTS.md`: engine purity rules

When you add a nested `AGENTS.md`, add a sibling `CLAUDE.md` containing `@AGENTS.md` and list it above.

## What this is
aid20 is an AI-assisted tabletop RPG tool. Rulebooks (PDFs) are **compiled** into a structured, executable ruleset. A deterministic **rules engine** computes character state from an **event log**. An AI agent helps users through chat, but **only proposes** changes; the engine validates and the user confirms. The character sheet UI is **generated from the ruleset schema**, not hand-written per game system.

First ruleset: D&D SRD 5.2 (CC-BY-4.0).

## Read before working
- `docs/README.md`: map of the docs
- `docs/roadmap.md`: milestones; **only work on the current milestone**
- `docs/specs/architecture.md`: packages, boundaries, runtime
- `docs/specs/ruleset-format.md`: compiled ruleset format (v0)
- `docs/specs/event-model.md`: events and replay (v0)
- `docs/specs/infra.md`: AWS and Terraform
- `docs/adr/`: decisions already made. Don't re-litigate them; propose a new ADR if one seems wrong.
- Nested agent rules (read when working in that area): `infra/AGENTS.md` (Terraform), `packages/engine/AGENTS.md` (the pure engine).

If a spec and the code disagree, or a spec is ambiguous, **stop and ask** rather than guessing. Specs are v0 and are expected to change. When you change behavior that a spec describes, update the spec in the same change.

## Non-negotiable principles
1. **The AI never owns state or math.** No LLM output is written to character state directly. Every change is an event validated by the engine.
2. **The engine is pure.** `packages/engine` has no I/O, no AWS SDK, no network, no clock, no randomness. Rolls come in as recorded events.
3. **Store choices, compute everything else.** Never persist derived values (AC, modifiers…) as the source of truth.
4. **Widgets emit intents, not edits.** UI components never validate rules or compute values. They render engine output and dispatch intents.
5. **Every computed value carries provenance** (rule ID, inputs, citations).
6. **Stable IDs are a contract.** Never rename a field or rule ID casually; corrections, overlays and citations depend on them.

## Stack
- TypeScript everywhere, strict mode. Node 26 LTS (ADR 0014). pnpm workspaces.
- Schemas: zod v4 (types + JSON Schema export).
- Expressions: CEL via `@marcbachmann/cel-js`.
- Tests: Vitest. Lint/format: Biome.
- Web: Vite + React + Tailwind + shadcn/ui.
- API: Hono (runs locally on Node and on AWS Lambda).
- AWS: Bedrock (Converse API, Knowledge Bases with S3 Vectors), DynamoDB, S3. Provisioned with **Terraform** (`infra/`).
- CI: GitHub Actions.

## Commands
(Filled in during M0. Keep this section current.)
```
pnpm install
pnpm check        # biome + typecheck + tests, the same as CI
pnpm test         # vitest
```
(`pnpm dev` arrives with the web app in M2.)

## Conventions
- Small, focused PRs, one task from the milestone's `tasks.md` at a time where practical.
- Conventional commits (`feat:`, `fix:`, `docs:`, `infra:`, `test:`, `chore:`).
- Tests are part of every change that touches behavior. Engine code requires unit tests; ruleset changes require gold-character tests to pass.
- No new runtime dependency without saying why in the PR description.
- Prefer boring, explicit code over clever abstractions. The owner is an experienced React developer, new to Terraform and to schema-driven UI. Explain non-obvious patterns briefly in comments or the PR description.
- Never commit secrets, `.env` files, Terraform state, or rulebook PDFs.

## Spec-driven workflow
Each milestone gets a feature spec in `docs/milestones/<milestone>/` with `requirements.md`, `design.md` and `tasks.md`. Write the spec first, get the owner's review, then implement task by task and check tasks off as you go.

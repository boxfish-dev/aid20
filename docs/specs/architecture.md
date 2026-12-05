# Architecture (v0)

## Repo layout
```
/
├── AGENTS.md, CLAUDE.md
├── apps/
│   ├── web/            Vite + React SPA (sheet, wizard, chat, review UI)
│   └── api/            Hono app; runs on Node locally, Lambda later (M4)
├── packages/
│   ├── schema/         zod schemas + TS types: ruleset, events, layout spec, intents
│   ├── engine/         PURE: replay, CEL evaluation, validation, provenance, linter
│   ├── ui/             widget registry, renderer, widgets, intent dispatcher
│   ├── kb/             Bedrock KB retrieval client (M3)
│   └── compiler/       corpus → ruleset compiler, correction replay (M5)
├── content/
│   └── srd-5.2/        ruleset.json, conventions.md, corrections/, gold/
├── infra/              Terraform (see docs/specs/infra.md)
└── docs/               specs, ADRs, roadmap, milestones/ (per-milestone feature specs)
```

## Dependency rules (enforced by review; add a lint rule when practical)
- `schema` depends on nothing internal.
- `engine` depends only on `schema` and the CEL library. **No I/O, no AWS SDK, no `Date.now()`, no `Math.random()`.** It runs in the browser and in Node.
- `ui` depends on `schema` and `engine` (types + calling the engine). It contains **no game-rule logic**.
- `apps/web` depends on `ui`, `engine`, `schema`. It talks to `apps/api` only over HTTP.
- `apps/api` depends on `engine`, `schema`, `kb`. It owns all AWS access except build-time scripts.
- `compiler` depends on `schema`, `engine` (for linting and tests), `kb`.

## Runtime (POC)
```
Browser (apps/web)
  ├─ engine (in-browser): replay + compute for instant UI and what-ifs
  └─ HTTP → apps/api (local Node in M4; Lambda later)
               ├─ engine (authoritative validation before persisting events)
               ├─ Bedrock Converse (agent, tool use)
               ├─ Bedrock Knowledge Base (rules corpus retrieval)
               └─ DynamoDB (event log)
```
Until M4 there is no API: the web app runs the engine against local content and keeps events in memory or localStorage.

The **same engine** runs in the browser and the API. The API re-validates every event before persisting, so a modified client can't corrupt state.

## Core flows
**Compute a sheet:** load ruleset (+ overlays later) → replay the character's events on a branch → engine evaluates fields in dependency order → `ComputedSheet { values, provenance, pendingChoices, issues }` → UI renders via the registry.

**User changes something:** widget dispatches an `Intent` → mapped to a proposed `Event` → engine validates → if valid, preview the diff → user confirms → event appended.

**Agent changes something (M4):** agent calls `propose_change` with event(s) → engine validates → API returns the diff + reasons → UI shows a confirm card → user confirms → event appended. The agent can never append directly.

**Rule question (M3/M4):** agent calls `lookup_rule` → KB retrieval with citations. If the engine reports `unresolved` for a needed rule, the agent says so, cites the text, and asks the user ("always, or just this once?").

## Configuration
- Model IDs, region, KB ID and table names come from environment/config, never hard-coded.
- Local dev uses the owner's AWS profile; CI uses GitHub OIDC.

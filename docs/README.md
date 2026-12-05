# Docs map

| Path | What | Audience |
|---|---|---|
| `AGENTS.md` (root and nested) | Rules for AI coding agents | Agents |
| `docs/roadmap.md` | Milestones and their exit criteria | Everyone |
| `docs/specs/` | **Normative** specs: what the system must do. Code types and JSON Schemas become the source of truth as they're written; specs then explain them. | Agents + owner |
| `docs/adr/` | Architecture decision records: one decision each, with context and consequences | Agents + owner |
| `docs/milestones/<milestone>/` | Per-milestone feature specs (requirements / design / tasks) | Agents + owner |
| `content/` | Runtime content: compiled rulesets, conventions, corrections, gold characters. Product data, not documentation. | Engine + compiler |

**Design docs** (rationale, rejected alternatives, brainstorming) live outside the repo in the owner's Claude project and are **not** agent context. If something here seems to lack a rationale, check the ADRs, then ask.

Precedence when documents conflict: code types/schemas > specs > ADRs > milestone specs. Fix the loser in the same change.

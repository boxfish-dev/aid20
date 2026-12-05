# Roadmap

Work one milestone at a time. Each milestone gets a spec in `docs/milestones/<id>/` before implementation.

The POC demo script (target for the end of M4/M5):
> Create a level-1 character by chat and wizard → view the sheet → ask "why is my AC 16?" → what-if level 2 → commit it → add one house rule and watch the sheet change.

---

## M0: Foundation (`m0-foundation`)
Repo, tooling, CI and Terraform basics. No product features.
- pnpm workspace with empty packages per `docs/specs/architecture.md`; TypeScript strict; Biome; Vitest; `pnpm check`.
- GitHub Actions `ci.yml`: install → biome → typecheck → test on every PR and on push to `main`.
- `infra/bootstrap/`: state bucket (versioned, encrypted, public access blocked) + an AWS Budgets alert. Local state, applied once by the owner.
- `infra/envs/dev/`: S3 backend with `use_lockfile = true`, provider pinned, no resources yet beyond tags/data sources.
- `infra/modules/github-oidc/`: OIDC provider + a **read-only plan** role for CI.
- GitHub Actions `infra.yml`: `terraform fmt -check`, `validate`, and `plan` on PRs touching `infra/` (plan posted as a PR comment). **No apply in CI** during the POC.
- Fill in the Commands section of `AGENTS.md`.

**Exit:** `pnpm check` is green locally and in CI; the owner has run `terraform apply` for bootstrap and dev; PR plans appear on infra PRs.

## M1: Engine core (`m1-engine-core`)
No AWS, no UI. Pure TypeScript.
- zod schemas for the ruleset format and events (`packages/schema`), exporting JSON Schema.
- Hand-authored mini ruleset in `content/srd-5.2/`: about 10 fields (six ability scores + modifiers, level, proficiency bonus, max HP, AC with armor and unarmored defense, 3–4 skills), a few classes, one procedure (create character).
- `packages/engine`: load ruleset → replay events → evaluate CEL formulas in dependency order → return values with provenance. Validation of proposed events with human-readable reasons.
- Ruleset linter v0 (deterministic checks: dangling inputs, cycles, duplicate targets, CEL type check, missing citations).
- Gold characters (3–5) with expected values; tests replay and compare.
- Branches (what-if) and corrections (supersedes) in replay.

**Exit:** gold tests pass; `explain(fieldId)` returns a full provenance tree; the linter reports a seeded broken ruleset correctly.

## M2: Generated UI (`m2-generated-ui`)
- `packages/ui`: widget registry with ranked testers, renderer, auto-layout from schema, layout spec (JSON + schema), intent dispatcher.
- Widgets: score, derived-value (with "why?" popover), resource-pool, proficiency-list, choice + JSON fallback.
- `apps/web`: load the mini ruleset + a gold character, render the sheet, dispatch intents to the **engine running in the browser** (no API yet), creation wizard from the procedure's step graph, what-if branch with diff view.
- Storybook with fixture data for each widget.

**Exit:** create a character through the wizard and see a correct sheet with working "why?" explanations, all in the browser.

## M3: Rules corpus (`m3-rules-corpus`)
- Terraform `modules/rules-kb`: source bucket, S3 Vectors bucket + index, Bedrock Knowledge Base, data source with foundation-model parsing, IAM.
- Script to upload the SRD PDF and start ingestion.
- `packages/kb`: thin client for retrieval with citations; CLI to query.

**Exit:** a CLI query returns relevant SRD passages with page citations.

## M4: Agent (`m4-agent`)
- Agent–engine contract spec (`docs/specs/agent-engine-contract.md`), written at the start of M4.
- `apps/api` (Hono): chat endpoint using Bedrock Converse with tools `lookup_rule`, `get_character`, `list_options`, `propose_change`; unresolved-rule fallback language.
- DynamoDB event store (`modules/data`), replacing local storage.
- Web: chat panel, proposed-change diff with confirm/reject, inline choice widgets in chat.
- Token usage logging per request.

**Exit:** the demo script works end to end except the house rule.

## M5: Compiler v0 + overlays (`m5-compiler`)
- Compiler: walk the parsed corpus → statements → rule nodes for a defined slice; compare to the hand-authored ruleset (the gold standard).
- Compile review: plain table UI, priority sort, correction records with exact replay, run report.
- Overlays: house-rule layer with precedence; "why?" shows all layers.

**Exit:** the full demo script, plus a compile run report showing auto-applied corrections on recompile.

---
Later (not scheduled): play history, DM assistance, combat timeline, real-time sync, auth/multi-user, modules and locations, mobile layouts, AI-assisted compile checks, deployment (Lambda + CloudFront).

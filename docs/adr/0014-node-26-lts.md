# 0014: Node.js 26 LTS (supersedes the Node version in 0001)

- Status: accepted
- Date: 2026-12-04

## Context
ADR 0001 chose Node 22 LTS. There was no reason tied to 22 specifically; it was the current LTS line when the project was planned. By December 2026, Node 22 has been in maintenance since October 2025 and reaches end of life on 2027-04-30, which is inside the POC's likely lifetime. Node 26 became Active LTS on 2026-10-28 (end of life 2029-04-30). AWS Lambda supports `nodejs26.x`, so the later Lambda deployment of `apps/api` isn't a constraint. Every tool in the repo supports Node 26: pnpm 12, TypeScript 7, Biome 2.6, Vitest 5.

## Decision
Use Node 26 LTS everywhere: `.node-version` is `26`, `engines.node` is `>=26 <27`, and `@types/node` tracks `^26`. Everything else in ADR 0001 stands.

## Consequences
- About two more years of LTS support than Node 22, and no forced upgrade in the middle of the POC.
- Node 25+ no longer bundles **corepack**. CI is unaffected (`pnpm/action-setup` installs pnpm itself). Locally, install it once per Node install with `npm install -g corepack && corepack enable pnpm`, so `packageManager` keeps choosing the pnpm version.
- Library code still targets ES2023 (`tsconfig.base.json`), because `engine`, `schema` and `ui` also run in browsers. The Node version doesn't change that.
- Revisit when Node 28 becomes LTS (October 2028) or if Lambda support lags.

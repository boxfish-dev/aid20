# 0004: CEL for rule expressions

- Status: accepted
- Date: 2026-11-30

## Context
Compiled rules need a safe, small, readable expression language that an AI can generate and a human can review.

## Decision
Use the Common Expression Language via `@marcbachmann/cel-js` (zero dependencies, sandboxed, non-Turing-complete, type checking via `Environment`/`check`). Chosen without a bake-off to keep momentum. Avoid `expr-eval` (CVE-2025-12735).

## Consequences
Readable expressions in review; type checking gives the compiler a free first validation pass; CEL is a spec, so other-language implementations exist. Watch: integer division truncates (use `abilityMod`/`floorDiv`), integers come back as BigInt, single maintainer. Revisit if any of these bite.

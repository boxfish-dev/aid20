# 0011: Compile linter, priority queue and correction memory

- Status: accepted (deterministic checks in M1; the rest in M5)
- Date: 2026-11-30

## Context
Compiled rulesets will have errors, and during development the same source will be recompiled many times. Fixes must not be redone by hand each time.

## Decision
- A linter runs checks (each with an ID and severity): dangling inputs, cycles, orphans, duplicate targets, CEL type errors, missing citations, coverage gaps, gold-test failures; later, AI-assisted checks (contradictions, near-duplicates, unclear rules).
- Each node gets a priority score from worst severity, issue count, confidence and **blast radius** (number of dependents). The review queue is sorted by it.
- New problem types become new checks + fixtures (a growing problem catalog).
- Reviewer fixes are stored as correction records keyed by node ID + `sourceHash`. On recompile: exact match → auto-apply; changed → suggest; missing target → flag as stale. Recurring corrections are distilled into compiler prompt guidance or conventions.

## Consequences
Stable IDs and source hashes are load-bearing. "Corrections needed per compile" becomes the compiler's progress metric.

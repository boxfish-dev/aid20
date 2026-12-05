# 0006: Rule variations are overlays with explicit precedence

- Status: accepted (implementation in M5)
- Date: 2026-11-30

## Context
Tables use house rules, DM rulings and character-specific exceptions. Editing the compiled core for these would make it stop reflecting the source text.

## Decision
Layers, lowest to highest: core → supplements → house rules → character exceptions → rulings. Each overlay entry patches nodes by stable ID (add / replace / disable / change a parameter) with who/when/why/scope. Characters pin core version + overlay versions. When the core changes underneath an overlay, the overlay is flagged for review.

## Consequences
The core stays faithful to the text; every departure is visible and reversible. Provenance must report which layer produced a value. Compile **corrections** (fixing compiler mistakes) are a separate store, not overlays.

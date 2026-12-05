# 0008: Widgets emit intents, not edits

- Status: accepted
- Date: 2026-11-30

## Context
If widgets validated rules or computed values, rule logic would spread through the UI and differ per game system.

## Decision
Widgets render engine output and dispatch typed intents (`make_choice`, `spend_resource`, `set_value`…). Intents become proposed events; the engine validates and returns issues and the diff. Disabled options show engine-supplied reasons.

## Consequences
One place for validation. Widgets are simple and reusable. Every interaction round-trips through the engine (cheap, since it runs in the browser).

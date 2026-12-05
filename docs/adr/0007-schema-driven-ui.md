# 0007: Schema-driven UI: semantic types, widget registry, layout spec

- Status: accepted
- Date: 2026-11-30

## Context
We don't want to hand-build a frontend per game system.

## Decision
Fields carry a `semantic` type. A registry maps fields to React widgets via ranked tester functions, with a JSON fallback so nothing fails to render. A JSON layout spec (validated by its own schema) arranges fields; it's auto-generated from the schema by default and editable by the AI via JSON Patch. The AI arranges and configures registered components; it never writes UI code at runtime.

## Consequences
New game systems mostly reuse widgets. Truly new mechanics need a new semantic type + widget (developer work). The creation wizard, diff view and chat-embedded widgets reuse the same registry.

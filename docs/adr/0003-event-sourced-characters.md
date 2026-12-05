# 0003: Event-sourced characters

- Status: accepted
- Date: 2026-11-30

## Context
We need undo, audit trails, what-if branches, corrections that preserve history, "why?" explanations, and later, play history.

## Decision
Characters are append-only event logs (choices, rolls, level-ups, temporary-state changes). State is derived by replay. Derived values are never stored as truth. What-ifs are branches; corrections supersede earlier events.

## Consequences
Replay must stay fast (fine at character scale; add snapshots if needed). Event schemas become a long-lived contract and need versioning.

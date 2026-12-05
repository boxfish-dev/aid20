# 0009: Rolls are recorded events with a `source`

- Status: accepted
- Date: 2026-11-30

## Context
Replay must be deterministic. Players often roll physical dice or use their own tables.

## Decision
Every value-producing event records `source`: `auto | manual | physical-roll | table`. Roll results are generated outside the engine and recorded; replay never re-rolls. Roll mode (auto / manual / ask) is a per-character, per-context preference. Physical-roll entry should be one tap.

## Consequences
Deterministic replay and roll history. The UI needs a fast manual-entry path.

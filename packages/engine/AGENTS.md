# AGENTS.md: packages/engine

The engine is the source of truth for all game math and validation. Rules here are strict.

- **Pure.** No I/O, network, filesystem, AWS SDK, `Date`, `Math.random`, environment variables, or global mutable state. Inputs in, outputs out. It must run unchanged in the browser and in Node.
- **Deterministic.** Same ruleset + same events = same output, always. Rolls arrive as recorded events.
- **Never guess.** Missing, failing or low-confidence rules produce `unresolved` with a reason. No silent defaults.
- **Provenance on everything.** Every computed value can be explained back to rule IDs, input values and citations.
- **Errors are data.** Validation returns structured, human-readable issues; it doesn't throw for rule violations. Throw only for programmer errors (malformed ruleset after schema validation passed, etc.).
- **CEL boundary.** Convert BigInt ↔ number at the boundary. Use `abilityMod`/`floorDiv`, never raw integer division, for rounding-down math.
- **Tests:** unit tests for each module, plus the gold-character suite in `content/*/gold/`. A change that alters any gold value must explain why in the PR.

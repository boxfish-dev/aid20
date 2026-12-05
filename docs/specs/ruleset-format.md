# Compiled ruleset format (v0)

The contract between the compiler (or a human author), the engine, the UI and overlays. Defined as zod schemas in `packages/schema`; this doc explains them. **v0: expect changes during M1. Update this doc with the schemas.**

## Files
```
content/srd-5.2/
  ruleset.json        manifest + fields + nodes (may be split into several files later)
  conventions.md      implicit-convention steering doc (human-readable)
  corrections/        compile correction records (M5)
  gold/               gold characters: events + expected values
```

## Manifest
```ts
{
  id: "srd-5.2",
  version: "0.1.0",            // semver; characters pin to this
  source: { title: "System Reference Document 5.2", license: "CC-BY-4.0", attribution: "..." },
  functions: ["abilityMod", "table", "floorDiv"]   // custom CEL functions this ruleset needs
}
```

## Stable IDs
- Lowercase, dot-separated, namespaced by kind: `ability.str.score`, `ac`, `skill.athletics.bonus`, `rule.ac.unarmored.barbarian`, `class.fighter`, `proc.create-character`.
- Field IDs double as CEL paths: `ability.str.score` is member access on the evaluation context, so the engine builds a nested object from dotted IDs.
- IDs are **never reused** for a different meaning. Renames require a migration note.
- Compiler-produced nodes carry `origin: "compiled"` and `sourceHash` (sha256 of the normalized source statement). Hand-written nodes carry `origin: "authored"`. Correction replay keys on `id` + `sourceHash`.

## Fields
```ts
FieldDef {
  id: string
  label: string
  type: "integer" | "number" | "boolean" | "string" | "list" | "object"
  semantic: SemanticType        // drives widget selection
  kind: "input" | "derived"     // input = set by choices/events; derived = computed by rules
  combine?: "single" | "max" | "sum" | "priority"   // how multiple applicable rules for this target combine (default "single")
  group?: string                // layout hint, e.g. "abilities", "combat"
  citations?: Citation[]
}

SemanticType =
  "score" | "derived-value" | "resource-pool" | "slot-track" | "proficiency-list" |
  "choice" | "collection" | "condition-set" | "dice-expression" | "text" | "reference"
```

## Nodes
All nodes share: `id`, `kind`, `citations: Citation[]`, `origin`, `sourceHash?`, `confidence?` (0–1, compiled only), `conventions?: string[]` (convention IDs relied on), `status: "draft" | "approved"`.

**formula**: computes a derived field.
```ts
{ kind: "formula", target: "ac", expr: "10 + dex.mod + con.mod",
  inputs: ["dex.mod", "con.mod"], when?: "equipped.armor == null && class.id == 'barbarian'",
  priority?: number }
```
- `inputs` must list every field `expr` and `when` reference (the linter checks this).
- Several formulas may target one field; the field's `combine` decides the result. `max` = best applicable (AC options), `sum` = stacking bonuses, `priority` = highest-priority applicable formula wins.

**choice**: a decision the player makes.
```ts
{ kind: "choice", id: "choice.class", target: "class.id", count: 1,
  options: { catalog: "class" } | { ids: string[] },
  prereq?: string /* CEL, evaluated per option with `option` bound */,
  reasonIfBlocked?: string /* template for the UI */ }
```

**entity**: catalog entries (classes, species, backgrounds, items, spells…).
```ts
{ kind: "entity", id: "class.fighter", catalog: "class", label: "Fighter", data: { hitDie: 10, ... } }
```

**table**: lookups such as proficiency bonus by level. Accessed in CEL via `table("table.proficiency-bonus", level)`.
```ts
{ kind: "table", id: "table.proficiency-bonus", key: "level", rows: [{ key: 1, value: 2 }, ...] }
```

**procedure**: a step graph (character creation, level-up).
```ts
{ kind: "procedure", id: "proc.create-character",
  steps: [{ id: "step.class", label: "Choose a class", choices: ["choice.class"], dependsOn: [] }, ...] }
```

## Citation
```ts
{ doc: "srd-5.2", page: number, section?: string, quote?: string /* ≤ 15 words */ }
```

## CEL notes (gotchas to handle in M1)
- **Integer division:** CEL integer division truncates toward zero, but ability modifiers round **down** (score 9 → −1). Use a custom `abilityMod(score)` or `floorDiv(a, b)` function, never `(score - 10) / 2`. This is the canonical example of a convention ("round down unless stated otherwise").
- **BigInt:** `@marcbachmann/cel-js` returns CEL integers as JS `BigInt`. The engine must convert at the boundary (context in, results out) so the rest of the app sees plain numbers.
- **Declared inputs check:** determine in M1 how to extract referenced identifiers (parsed AST, or evaluating with a tracking context) so the linter can verify `inputs`.
- Type-check every expression against the field schema (`Environment` + `check`) at load time and in the linter.

## Provenance (engine output)
```ts
Provenance {
  fieldId, value,
  ruleId: string | null,              // null for input fields
  combine?: { strategy, candidates: { ruleId, value, applied: boolean }[] },
  inputs: { fieldId, value }[],       // recurse via explain(fieldId)
  citations: Citation[],
  layer: "core"                       // later: "supplement" | "house" | "character" | "ruling"
}
```

## Unresolved
If a needed rule is missing, low-confidence (below a threshold), or its expression fails, the engine marks the field `unresolved` with a reason, instead of guessing. The UI shows it as unresolved; the agent falls back to cited rule text.

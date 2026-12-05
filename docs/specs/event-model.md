# Event model (v0)

Characters are event-sourced. State = replay(events on a branch) through the engine with a pinned ruleset. **v0: refine during M1.**

## Event envelope
```ts
Event {
  id: string                 // ULID
  characterId: string
  branch: "main" | string    // what-if branches use their own id
  seq: number                // per character+branch, monotonic
  type: EventType
  payload: object            // validated per type
  actor: { kind: "user" | "agent" | "system", id: string }
  source?: "auto" | "manual" | "physical-roll" | "table"   // required on value-producing events
  timeline: { kind: "narrative", id: string }
          | { kind: "encounter", id: string, round: number, turn: number }
  location?: string          // free text for now
  supersedes?: string        // event id; makes this a correction
  rulesetPin: { core: string /* "srd-5.2@0.1.0" */, overlays: string[] }
  ownerId: string            // placeholder until auth
  campaignId?: string
  recordedAt: string         // wall-clock ISO time, set by the API/app layer, never by the engine
}
```
Encounter timelines are reserved for later; the POC only uses narrative timelines.

## Event types (M1)
| type | payload | notes |
|---|---|---|
| `character.created` | `{ name }` | first event |
| `choice.made` | `{ choiceId, selected: string[] }` | class, species, skills, feats… |
| `roll.recorded` | `{ purpose, expression, results: number[], total }` | `source` = auto / manual / physical-roll / table |
| `value.set` | `{ fieldId, value }` | for input fields set directly (e.g. point-buy scores) |
| `level.gained` | `{ classId }` | |
| `resource.changed` | `{ fieldId, delta }` | temporary state (HP, slots) |
| `rest.taken` | `{ kind: "short" \| "long" }` | resets temporary state per rules |
| `note.added` | `{ text }` | narrative; no mechanical effect |

## Kinds of change
- **Commit:** append to `main`.
- **What-if:** append to a branch created from `main` at a given `seq`. Validated exactly like `main`. Discard = delete the branch. Merge = re-append the branch's events onto `main` (rebase); if they conflict with events added since, ask the user.
- **Correction:** a new event with `supersedes`. Replay skips superseded events. Both are kept.
- **Temporary state:** `resource.changed` / `rest.taken`. Kept out of "build history" views.

## Rolls
Rolls are generated **outside** the engine (UI dice service, or entered manually) and recorded as `roll.recorded`. Replay never re-rolls. Roll-mode preference (auto / manual / ask) is per character and context; this is a UI/app setting, not an event.

## Validation
`engine.validate(state, proposedEvents) → { ok, issues: { code, message, fieldId?, ruleId? }[], diff }`. Messages are human-readable and safe to show directly ("Requires Strength 13; yours is 11").

## Storage
- M1–M2: in memory / localStorage.
- M4: DynamoDB single table: `PK = CHAR#<characterId>`, `SK = BR#<branch>#SEQ#<zero-padded seq>`. Conditional write on `SK` to prevent seq collisions.

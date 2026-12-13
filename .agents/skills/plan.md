# Skill — plan

**Use when** the work is understood and the next turn is a *fast, literal* Act model (DeepSeek
Flash, a small local model, a fresh session with no memory of the interview). The output is the one
artifact that turn reads: a `PLAN.md` specific enough that it cannot invent anything.

This is the middle third of Research → Plan → Implement, and it exists because "the plan is in the
conversation" does not survive the handoff. `/research` answers *what is there*; `/spec` answers
*what done means*; neither states which script owns the change, what the exact values are, or what
the Act model is forbidden to touch — so the Act model decides those itself, differently every run.

## Steps

1. **Hydrate before writing a line.** `repo_hydrate` / `python Tools/hydrate.py --feature "<query>"`
   for the branches, ADRs and suites, then `python Tools/context_pack.py <symbol or path>` for each
   file the change will touch. A plan written from memory is the guess this skill removes — and the
   linter refuses a path it cannot open.

2. **Resolve every blank with the user, now.** Ask through `ask_question` for anything the code
   cannot answer: the exact duration, curve, offset, colour, hotkey, copy, or tie-break. One
   question at a time, the way `grill-with-docs` walks a tree. A blank left for the Act model is a
   design decision made by the least-informed participant.

3. **Pick the tier.** `standard` for a feature or anything over two files; `micro` for a one- or
   two-file fix. The tier changes two things — the edge-case table and the mandatory, empty
   `Open Questions` heading — and nothing else.

4. **Write `PLAN.md` from the template.** The shape is
   [`../templates/execution_plan.md`](../templates/execution_plan.md), which the linter parses:
   Persona & Task (with blast radius, reversibility and the flag), Context & References (anchored
   findings, the File Touch Map, the Do Not Touch list), Constraints (locked values, typed
   contracts, the edge-case table), the output protocol, and the steps with their `Check:` lines.
   Keep the `PLAN.md` name: `Tools/session_context.ps1` reads it as the durable half of the
   checklist, beside `HANDOFF.md`.

5. **Lint it, and do not hand off red.** `python Tools/check_plan.py PLAN.md` — every finding names
   its line. `TBD`, `as needed`, `<a blank>`, an anchor outside its file, a `Current Behaviour` with
   no anchor, a box with no command, a `CREATE` of a file that already exists, a path in both the
   touch map and `Do Not Touch`, a row with no responsibility, the same file on two rows, a third
   file under `--tier micro`, a player-facing edit with no real-input proof, a `Data/json/` edit
   with no validator step, a flag with no flag-off step, a flag `features.json` does not know, a
   non-empty `Open Questions`: each is the Act model's next improvisation, refused here while it
   costs a sentence.

6. **Hand off, then stop.** State the tier, the step count and the `OK:` line. Implementation
   belongs to Act mode reading `PLAN.md`, not to this turn extending it — a plan that keeps growing
   becomes the implementation, and the clean handoff never happens.

## Guardrails

- **The persona is a constraint, not decoration.** "Senior Godot 4 UI engineer on the battle HUD"
  recruits the engine's own idioms (typed signals, `Tween` in `_ready`, input blocked during a
  fade); "game developer" recruits nothing this repository's gates accept.
- **A locked value needs a source.** If it came from the user, say so; if it came from
  `Data/json/` or a constant, cite the line. An invented number is a guess with a number on it.
- **`Do Not Touch` earns its lines.** Name the `.tscn`, the trunk script or the control path the
  change must leave alone, and the reason — a fast model fills an unstated boundary with a
  refactor nobody asked for.
- **Two tiers, one standard.** `micro` drops the table, never the persona, the touch map, the
  locked values, the contracts or the `Check:` lines.

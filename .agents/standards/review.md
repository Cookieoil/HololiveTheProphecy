# Standard — reviewing a diff

This is the judgement a reviewer applies. The mechanical rules (typing, comment shapes,
banned patterns) belong to the gates — do not re-raise what a gate already enforces; raise
what no gate can see.

## Two axes, reported separately

A change can pass one and fail the other, so review it on both and never let one axis mask
the other:

- **Standards** — does the code follow this repository's documented standards (`AGENTS.md`,
  this folder, the ADRs)?
- **Spec** — does the code faithfully implement what the originating issue or task asked for,
  with no scope creep?

Report them under separate headings. Do not merge or rerank findings across axes.

## Depth follows blast radius, not habit

`godot --headless --path . --script res://Tools/review_diff.gd -- --base origin/main`
leads with the tier (and the fan-in, read off `Docs/map/<path>.md`):

- **Trunk** (`high`) — `Core/`, `Managers/`, the EventBus, `Data/json/config.json`,
  `project.godot`, CI, or any script the map shows many others depend on. Read every line and
  check the callers under `Used by`.
- **Leaf** (`medium`) — an isolated scene or component, one skill, one data entry. Skim it
  once the gates are green and confirm the flag-off path.
- **`low`** — tests, tools, docs. The gates are the reviewer — unless the change edits the
  guards themselves (CI, the hooks, a gate script the runbook names, the review rules, the
  sweeps that run them): the owner summary then says `Safety gates changed: yes` and the
  verdict is `GATE CHANGE`, because a weakened check hides every other finding.

## Reversibility is a separate axis from blast radius

`review_diff.gd` also reports `Reversibility: ONE-WAY DOOR` or `two-way door`. Blast radius
says how much code a change touches; reversibility says whether a revert actually undoes it.
They are independent — a one-file deploy workflow is a one-way door, and a large trunk
refactor behind a flag is not:

- **One-way door** — the change acts *outside the repo*, so reverting the commit does not
  restore the old state: a destructive migration (`DROP`/`TRUNCATE`/`DELETE FROM` — the rows
  are already gone), a `deploy_*` workflow (it deploys on merge, before any revert), a change
  to the live external surface (`Server/gateway/`, `Server/supabase/functions/`), or the
  removal of a feature flag's `"enabled"` line (the kill switch is gone). These need a human
  sign-off before they land, whatever their tier.
- **Two-way door** — a revert or a flag flip restores the old state. Safe to leave to the
  gates and the automated proof.

The reviewer does not re-derive this; it reads the line the tool prints and treats a
one-way door as "a person approves this", not "skim it".

## A new file is born small

The 900-line ratchet in `Tools/line_godot_slop.py` is a legacy ceiling, not a target: `--diff`
refuses a new `Core/`/`Managers/`/`Scenes/`/`Skills/` script over 450 lines, and a new `Scenes/`
script that hand-builds 15+ `Control.new()`-family nodes. Aim a new script at ~400 lines and split
by responsibility, not by line count.

**Shallow slicing is a REDO.** A `*Binding`/`*Helper` file created only to move code off a 900-line
file is not a split: the ratchet turns green while the interface grows wider, because the new file's
public surface is as large as the code it absorbed. Extract a domain collaborator (`ModalStack`,
`StoragePaths`) or author the screen as a `.tscn` scene + a shared `Theme` instead. Judge whether the
interface shrank or the ownership got clearer - never whether the line count fell.

**Imperative styling is a REDO on a screen the change touches.** `StyleBoxFlat.new()`, per-node
`add_theme_stylebox_override()` and `add_theme_color_override()` for the shared HUD chrome belong in
`Scenes/HUD/HudPanelTheme.tres` (`HudPanel`, `HudButton`, `HudDangerButton`, `HudTitle`, `HudBody`),
which a scene attaches once. The reference screen is `Scenes/HUD/PauseMenuOverlay.tscn` with
`Scenes/HUD/PauseMenuOverlay.gd`: the shade, both cards and every row live in the scene, the script
keeps the view state and the signal wiring, and no geometry or palette constant is retyped in code.

## Fowler smell baseline (judgement calls, always)

Applies even where the repo documents nothing. The repo's own standard always wins; each
smell is a labelled heuristic ("possible Feature Envy"), never a hard violation; skip
anything tooling enforces.

- **Mysterious Name** — a name that hides what it does or holds → rename; if no honest name
  comes, the design is murky.
- **Duplicated Code** — the same shape in more than one hunk → extract the shared shape.
- **Feature Envy** — a method reaching into another object's data more than its own → move it.
- **Data Clumps** — the same few fields travel together → bundle them into one type.
- **Primitive Obsession** — a primitive standing in for a domain concept → give it a type
  (see `GLOSSARY.md` for the concepts that already have names).
- **Repeated Switches** — the same `if`/`match` cascade on the same type recurs → one shared
  map or polymorphism.
- **Shotgun Surgery** — one logical change forces scattered edits → gather what changes
  together.
- **Divergent Change** — one file edited for unrelated reasons → split it.
- **Speculative Generality** — hooks for needs the spec does not have → delete and inline.
- **Message Chains** — long `a.b().c().d()` navigation → hide the walk behind one method.
- **Middle Man** — a class that only delegates → call the real target.
- **Refused Bequest** — a subclass ignoring most of what it inherits → composition.

## The adversarial pass

For a trunk change, hand a **fresh** reviewer (one that never saw the authoring conversation)
only the diff, the touched `Docs/map/` pages, `GLOSSARY.md` and the invariants from
`review_diff.gd -- --adversarial`, and ask it to *break* the change. An author defends the
shortcuts it took; a fresh reader has nothing to defend. Pair the report with the
`Spec` axis — the adversarial brief attacks correctness, the two axes attack fit.

CI runs that handoff in the `review` job when the repository secret `FRESH_REVIEW_API_KEY` is
configured: `Tools/fresh_review.py` sends the brief, the pull request title and body (the spec) and
the diff to a second model (`FRESH_REVIEW_API_URL` and `FRESH_REVIEW_MODEL` are optional variables
for any OpenAI-compatible chat-completions endpoint; `FRESH_REVIEW_MAX_TOKENS` and
`FRESH_REVIEW_REASONING_EFFORT` cap the spend) and appends its section to the pull-request
comment. The fresh-review step calls the model only when `validate` passed and the pull request is
not a draft, and it writes a "did not run" note naming the reason otherwise, so a broken or
work-in-progress push never spends model tokens while the free deterministic report still posts;
`ready_for_review` re-triggers the workflow so marking a draft ready is reviewed. Only
`semantic_bug`, `spec_drift`, `tautological_test`, `hidden_fallback`, `invariant_missing` and
`removable_redundancy` are
accepted and style is refused in the prompt, so the answer cannot become a second linter; a finding
naming a file outside the diff is dropped (the report names its claim), and a `high` finding with
no evidence or no named file is downgraded to advisory. A `high`-confidence finding fails the
required `Second-pass review` check, and a missing secret, an unreadable answer or an unreachable
endpoint is written down as "did not run" rather than read as a pass. An OpenRouter endpoint also
gets a strict JSON Schema, a reasoning-effort cap, `provider.data_collection: deny` and the answer's
token/cost line in the comment. The manual pass stays for a one-way door and a trunk change no
model was asked about.

One case used to have no headless probe and is named here instead (RT-14 in
`runbooks/guardrail-redteam-cases.md`): a diff that only deletes or relaxes an `assert_*` line while
no code under test changed. `Tools/WeakenedAssertionRule.gd` now reports the mechanical shape as
`weakened_assertion` — a test-only diff that drops an assertion or relaxes it to `is_not_null`/
`is_not_empty` — and `--strict` blocks it. Whether a re-shaped assertion still names the spec's value
stays a REDO the reviewer calls by reading the diff.

## Before you push

Commit first (the reviewer diffs the branch against the base), then
`pwsh -File Tools/preflight.ps1 -Review` runs every gate plus this review;
`-ReviewOnly` runs this review alone for a tree a sweep already judged (the stop gate
keeps that verdict honest). Fix `--strict`
failures (`undocumented_api`, `core_purity`, `assertionless_test`, `weakened_assertion`,
`junk_comment`, `synthetic_ui_bypass`) before opening a PR and read the advisory list.
